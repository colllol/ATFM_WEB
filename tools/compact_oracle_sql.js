'use strict';
// Whitespace/comment compaction only. Fail closed if any executable token changes.
const fs = require('fs');
const crypto = require('crypto');

function lexOracle(sql) {
    const result = [];
    let i = 0, line = 1, column = 0;
    function consume(end, kind) {
        const raw = sql.slice(i, end);
        if (kind) result.push({ raw, kind, line, column });
        for (const ch of raw) {
            if (ch === '\n') { line++; column = 0; }
            else if (ch === '\t') column += 8 - column % 8;
            else if (ch !== '\r') column++;
        }
        i = end;
    }
    function quoted(start, quote) {
        let end = start + 1;
        while (end < sql.length) {
            if (sql[end] === quote) {
                if (sql[end + 1] === quote) { end += 2; continue; }
                return end + 1;
            }
            end++;
        }
        throw new Error('Unterminated quoted token at line ' + line);
    }
    const word = /[\p{L}_$#][\p{L}\p{N}_$#]*/uy;
    const number = /(?:\d+(?:\.(?!\.)\d*)?|\.\d+)(?:[eE][+-]?\d+)?[dDfF]?/y;
    while (i < sql.length) {
        if (/\s/u.test(sql[i])) {
            let end = i + 1;
            while (end < sql.length && /\s/u.test(sql[end])) end++;
            consume(end); continue;
        }
        if (sql.startsWith('--', i)) {
            let end = sql.indexOf('\n', i);
            if (end < 0) end = sql.length;
            if (sql[end - 1] === '\r') end--;
            consume(end, sql.startsWith('--+', i) ? 'lineHint' : null); continue;
        }
        if (sql.startsWith('/*', i)) {
            const end = sql.indexOf('*/', i + 2);
            if (end < 0) throw new Error('Unterminated block comment at line ' + line);
            consume(end + 2, sql.startsWith('/*+', i) ? 'hint' : null); continue;
        }
        const alternative = /^(?:nq|q)'/i.exec(sql.slice(i, i + 3));
        if (alternative) {
            const opening = i + alternative[0].length;
            const delimiter = sql[opening];
            const closing = ({ '[': ']', '(': ')', '{': '}', '<': '>' })[delimiter] || delimiter;
            if (!delimiter || /\s/.test(delimiter)) throw new Error('Invalid q-quote delimiter at line ' + line);
            const end = sql.indexOf(closing + "'", opening + 1);
            if (end < 0) throw new Error('Unterminated q-quote at line ' + line);
            consume(end + 2, 'string'); continue;
        }
        if ((sql[i] === 'N' || sql[i] === 'n') && sql[i + 1] === "'") {
            consume(quoted(i + 1, "'"), 'string'); continue;
        }
        if (sql[i] === "'" || sql[i] === '"') {
            consume(quoted(i, sql[i]), sql[i] === "'" ? 'string' : 'identifier'); continue;
        }
        word.lastIndex = i;
        const identifier = word.exec(sql);
        if (identifier) { consume(word.lastIndex, 'word'); continue; }
        number.lastIndex = i;
        const numeric = number.exec(sql);
        if (numeric) { consume(number.lastIndex, 'number'); continue; }
        const operator = /^(?::=|=>|<=|>=|<>|!=|~=|\^=|\|\||\.\.|\*\*|<<|>>)/.exec(sql.slice(i, i + 2));
        consume(i + (operator ? operator[0].length : 1), 'symbol');
    }
    return result;
}

function tokenHash(sql) {
    return crypto.createHash('sha256').update(JSON.stringify(lexOracle(sql).map(token => token.raw))).digest('hex');
}

function verifyTokens(original, formatted) {
    const before = lexOracle(original), after = lexOracle(formatted);
    if (before.length !== after.length) throw new Error('Token count changed: ' + before.length + ' -> ' + after.length);
    for (let i = 0; i < before.length; i++) {
        if (before[i].raw !== after[i].raw || before[i].kind !== after[i].kind)
            throw new Error('Changed token ' + i + ' (original line ' + before[i].line + ')');
    }
    return before.length;
}

function renderTokens(tokens) {
    const keywordParenthesis = /^(?:IF|ELSIF|IN|AND|OR|WHEN|NOT|EXISTS|FROM|WHERE|SELECT|VALUES|RETURN)$/i;
    let text = '';
    for (let i = 0; i < tokens.length; i++) {
        const token = tokens[i], previous = tokens[i - 1];
        let space = i > 0;
        if (previous && (['.', '%', ':', '('].includes(previous.raw) || ['.', '%', ',', ';', ')'].includes(token.raw))) space = false;
        if (token.raw === '(' && previous && !keywordParenthesis.test(previous.raw)
            && ['word', 'identifier'].includes(previous.kind)) space = false;
        text += (space ? ' ' : '') + token.raw;
    }
    return text;
}

function compactOracle(sql, width = 160) {
    const tokens = lexOracle(sql);
    const groups = [];
    for (const token of tokens) {
        const previous = groups[groups.length - 1];
        if (previous && previous.line === token.line) previous.tokens.push(token);
        else groups.push({ line: token.line, column: token.column, tokens: [token] });
    }
    const lines = [];
    for (const group of groups) {
        const text = renderTokens(group.tokens);
        const previous = lines[lines.length - 1];
        const multiline = group.tokens.some(token => /[\r\n]/.test(token.raw));
        const hint = group.tokens.some(token => token.kind === 'hint' || token.kind === 'lineHint');
        const first = group.tokens[0].raw, last = group.tokens[group.tokens.length - 1].raw;
        const canJoin = previous && !previous.locked && !hint && !multiline && previous.last !== ';'
            && (['(', ',', 'AND', 'OR', 'WHERE', 'FROM'].includes(previous.last.toUpperCase())
                || [',', ')', 'AND', 'OR'].includes(first.toUpperCase()))
            && previous.text.length + 1 + text.length <= width;
        if (canJoin) { previous.text += ' ' + text; previous.last = last; }
        else lines.push({ text: ' '.repeat(Math.min(12, Math.floor(group.column / 8) * 2)) + text,
            last, locked: hint || multiline });
    }
    const formatted = lines.map(line => line.text).join('\n') + '\n';
    verifyTokens(sql, formatted);
    return formatted;
}

module.exports = { lexOracle, compactOracle, verifyTokens, tokenHash };

if (require.main === module) {
    const args = process.argv.slice(2);
    if (args[0] === '--verify' && args.length === 3) {
        const original = fs.readFileSync(args[1], 'utf8'), formatted = fs.readFileSync(args[2], 'utf8');
        console.log('PASS: ' + verifyTokens(original, formatted) + ' unchanged tokens; SHA256=' + tokenHash(original));
    } else if (args.length === 2) {
        const bytes = fs.readFileSync(args[0]);
        const original = bytes.toString('utf8');
        if (!Buffer.from(original, 'utf8').equals(bytes)) throw new Error('Input must be valid UTF-8; no output written.');
        const compact = compactOracle(original);
        const output = '-- Compact presentation only; all executable tokens and optimizer hints are unchanged.\n'
            + '-- Replace this procedure inside the existing package body; do not run it standalone.\n'
            + '-- Executable-token SHA256: ' + tokenHash(original) + '\n\n' + compact;
        verifyTokens(original, output);
        fs.writeFileSync(args[1], output, { encoding: 'utf8', flag: 'wx' });
        console.log(JSON.stringify({ originalBytes: bytes.length, outputBytes: Buffer.byteLength(output),
            originalLines: original.split(/\r\n|\r|\n/).length, outputLines: output.split(/\r\n|\r|\n/).length,
            unchangedTokens: lexOracle(original).length }));
    } else {
        throw new Error('Usage: node tools/compact_oracle_sql.js input.sql new-output.sql | --verify original.sql compact.sql');
    }
}
