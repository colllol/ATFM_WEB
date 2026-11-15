using Oracle.ManagedDataAccess.Client;
using System;
using System.Collections.Generic;
using System.Data;
using System.Drawing;
using System.Text.RegularExpressions;
using System.Windows.Forms;

namespace OracleTableTransfer
{
    internal sealed class TriggerDialog : Form
    {
        private readonly string _connectionString;
        private readonly string _owner;
        private readonly string _table;
        private readonly DataGridView _grid = new DataGridView();
        private readonly Label _summary = new Label();
        private readonly Button _enable = new Button();
        private readonly Button _disable = new Button();
        private readonly Button _syncSequence = new Button();
        private readonly Button _refresh = new Button();

        public TriggerDialog(string connectionString, string qualifiedTable)
        {
            _connectionString = connectionString;
            var names = qualifiedTable.Split('.');
            _owner = names.Length == 2 ? names[0] : null;
            _table = names.Length == 2 ? names[1] : names[0];
            ValidateIdentifier(_owner, true);
            ValidateIdentifier(_table, false);

            Text = "Trigger bảng B - " + qualifiedTable;
            StartPosition = FormStartPosition.CenterParent;
            Size = new Size(900, 500);
            MinimumSize = new Size(700, 380);
            Font = new Font("Segoe UI", 9F);
            BuildUi();
            Shown += delegate { LoadTriggers(); };
        }

        private void BuildUi()
        {
            var root = new TableLayoutPanel { Dock = DockStyle.Fill, Padding = new Padding(12), RowCount = 3, ColumnCount = 1 };
            root.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            root.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            root.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            Controls.Add(root);

            _summary.AutoSize = true;
            _summary.Font = new Font("Segoe UI", 10F, FontStyle.Bold);
            _summary.ForeColor = Color.FromArgb(35, 102, 156);
            _summary.Margin = new Padding(0, 0, 0, 8);
            root.Controls.Add(_summary, 0, 0);

            _grid.Dock = DockStyle.Fill;
            _grid.AllowUserToAddRows = false;
            _grid.AllowUserToDeleteRows = false;
            _grid.ReadOnly = false;
            _grid.MultiSelect = true;
            _grid.SelectionMode = DataGridViewSelectionMode.FullRowSelect;
            _grid.AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill;
            _grid.RowHeadersVisible = false;
            _grid.Columns.Add(new DataGridViewCheckBoxColumn
            {
                Name = "SELECT_TRIGGER",
                HeaderText = "CHỌN",
                Width = 58,
                AutoSizeMode = DataGridViewAutoSizeColumnMode.None,
                ReadOnly = false
            });
            _grid.DataBindingComplete += delegate
            {
                foreach (DataGridViewColumn column in _grid.Columns)
                    column.ReadOnly = column.Name != "SELECT_TRIGGER";
            };
            _grid.CurrentCellDirtyStateChanged += delegate
            {
                if (_grid.IsCurrentCellDirty) _grid.CommitEdit(DataGridViewDataErrorContexts.Commit);
            };
            _grid.CellDoubleClick += delegate(object sender, DataGridViewCellEventArgs args)
            {
                if (args.RowIndex >= 0) ShowTriggerSource(_grid.Rows[args.RowIndex]);
            };
            root.Controls.Add(_grid, 0, 1);

            var actions = new FlowLayoutPanel { AutoSize = true, Dock = DockStyle.Fill, FlowDirection = FlowDirection.RightToLeft, Padding = new Padding(0, 10, 0, 0) };
            var close = new Button { Text = "Đóng", AutoSize = true };
            close.Click += delegate { Close(); };
            _refresh.Text = "Làm mới"; _refresh.AutoSize = true; _refresh.Click += delegate { LoadTriggers(); };
            _enable.Text = "Bật trigger"; _enable.AutoSize = true; _enable.BackColor = Color.FromArgb(40, 130, 70); _enable.ForeColor = Color.White; _enable.FlatStyle = FlatStyle.Flat;
            _disable.Text = "Tắt trigger"; _disable.AutoSize = true; _disable.BackColor = Color.FromArgb(190, 70, 55); _disable.ForeColor = Color.White; _disable.FlatStyle = FlatStyle.Flat;
            _syncSequence.Text = "Đồng bộ sequence"; _syncSequence.AutoSize = true; _syncSequence.BackColor = Color.FromArgb(35, 102, 156); _syncSequence.ForeColor = Color.White; _syncSequence.FlatStyle = FlatStyle.Flat;
            _enable.Click += delegate { ChangeSelectedTriggers(true); };
            _disable.Click += delegate { ChangeSelectedTriggers(false); };
            _syncSequence.Click += delegate { SynchronizeSelectedSequence(); };
            actions.Controls.Add(close);
            actions.Controls.Add(_refresh);
            actions.Controls.Add(_enable);
            actions.Controls.Add(_disable);
            actions.Controls.Add(_syncSequence);
            root.Controls.Add(actions, 0, 2);
        }

        private void LoadTriggers()
        {
            SetBusy(true);
            try
            {
                var data = new DataTable();
                const string sql =
                    "SELECT OWNER, TRIGGER_NAME, STATUS, TRIGGERING_EVENT, TRIGGER_TYPE " +
                    "FROM ALL_TRIGGERS " +
                    "WHERE TABLE_OWNER = NVL(:owner, SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA')) " +
                    "AND TABLE_NAME = :tableName ORDER BY STATUS DESC, TRIGGER_NAME";
                using (var connection = new OracleConnection(_connectionString))
                using (var command = new OracleCommand(sql, connection))
                using (var adapter = new OracleDataAdapter(command))
                {
                    command.BindByName = true;
                    command.Parameters.Add("owner", OracleDbType.Varchar2).Value = (object)_owner ?? DBNull.Value;
                    command.Parameters.Add("tableName", OracleDbType.Varchar2).Value = _table;
                    connection.Open();
                    adapter.Fill(data);
                    data.Columns.Add("DÙNG SEQUENCE", typeof(string));
                    data.Columns.Add("TÊN SEQUENCE", typeof(string));
                    foreach (DataRow row in data.Rows)
                    {
                        var source = ReadTriggerSource(
                            connection,
                            Convert.ToString(row["OWNER"]),
                            Convert.ToString(row["TRIGGER_NAME"]));
                        var sequences = ExtractSequenceNames(source);
                        row["DÙNG SEQUENCE"] = sequences.Count > 0 ? "CÓ" : "KHÔNG";
                        row["TÊN SEQUENCE"] = string.Join(", ", sequences);
                    }
                }
                _grid.DataSource = data;
                var enabled = 0;
                foreach (DataRow row in data.Rows)
                    if (string.Equals(Convert.ToString(row["STATUS"]), "ENABLED", StringComparison.OrdinalIgnoreCase)) enabled++;
                _summary.Text = "Tổng số: " + data.Rows.Count + " trigger — Đang bật: " + enabled + " — Đang tắt: " + (data.Rows.Count - enabled);
            }
            catch (Exception ex)
            {
                MessageBox.Show("Không thể đọc trigger của bảng B.\r\n" + ex.Message, "Lỗi Oracle", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
            finally { SetBusy(false); }
        }

        private void ShowTriggerSource(DataGridViewRow row)
        {
            var owner = Convert.ToString(row.Cells["OWNER"].Value);
            var triggerName = Convert.ToString(row.Cells["TRIGGER_NAME"].Value);
            try
            {
                string source;
                using (var connection = new OracleConnection(_connectionString))
                {
                    connection.Open();
                    source = ReadTriggerSource(connection, owner, triggerName);
                }

                using (var viewer = new Form())
                {
                    viewer.Text = "Nội dung trigger - " + owner + "." + triggerName;
                    viewer.StartPosition = FormStartPosition.CenterParent;
                    viewer.Size = new Size(900, 650);
                    viewer.MinimumSize = new Size(650, 420);
                    var sourceText = new TextBox
                    {
                        Dock = DockStyle.Fill,
                        Multiline = true,
                        ReadOnly = true,
                        ScrollBars = ScrollBars.Both,
                        WordWrap = false,
                        Font = new Font("Consolas", 10F),
                        BackColor = Color.White,
                        Text = source
                    };
                    viewer.Controls.Add(sourceText);
                    viewer.ShowDialog(this);
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show("Không thể đọc nội dung trigger.\r\n" + ex.Message, "Lỗi Oracle", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private void ChangeSelectedTriggers(bool enable)
        {
            var selected = new List<TriggerName>();
            foreach (DataGridViewRow row in GetCheckedRows())
            {
                var owner = Convert.ToString(row.Cells["OWNER"].Value);
                var name = Convert.ToString(row.Cells["TRIGGER_NAME"].Value);
                ValidateIdentifier(owner, false);
                ValidateIdentifier(name, false);
                selected.Add(new TriggerName { Owner = owner, Name = name });
            }
            if (selected.Count == 0)
            {
                MessageBox.Show("Vui lòng tick chọn ít nhất một trigger.", "Chưa chọn trigger", MessageBoxButtons.OK, MessageBoxIcon.Information);
                return;
            }

            var actionText = enable ? "bật" : "tắt";
            if (MessageBox.Show("Bạn có chắc muốn " + actionText + " " + selected.Count + " trigger đã chọn?", "Xác nhận", MessageBoxButtons.YesNo, MessageBoxIcon.Warning) != DialogResult.Yes)
                return;

            SetBusy(true);
            try
            {
                using (var connection = new OracleConnection(_connectionString))
                {
                    connection.Open();
                    foreach (var trigger in selected)
                    {
                        var sql = "ALTER TRIGGER " + trigger.Owner + "." + trigger.Name + (enable ? " ENABLE" : " DISABLE");
                        using (var command = new OracleCommand(sql, connection)) command.ExecuteNonQuery();
                    }
                }
                LoadTriggers();
                MessageBox.Show("Đã " + actionText + " " + selected.Count + " trigger.", "Thành công", MessageBoxButtons.OK, MessageBoxIcon.Information);
            }
            catch (Exception ex)
            {
                MessageBox.Show("Không thể " + actionText + " trigger. Tài khoản B cần quyền ALTER trên trigger.\r\n" + ex.Message, "Lỗi Oracle", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
            finally { SetBusy(false); }
        }

        private void SynchronizeSelectedSequence()
        {
            var checkedRows = GetCheckedRows();
            if (checkedRows.Count != 1)
            {
                MessageBox.Show("Vui lòng tick chọn đúng một trigger tự tăng ID để đồng bộ sequence.", "Chọn trigger", MessageBoxButtons.OK, MessageBoxIcon.Information);
                return;
            }

            var row = checkedRows[0];
            var triggerOwner = Convert.ToString(row.Cells["OWNER"].Value);
            var triggerName = Convert.ToString(row.Cells["TRIGGER_NAME"].Value);
            ValidateIdentifier(triggerOwner, false);
            ValidateIdentifier(triggerName, false);

            SetBusy(true);
            try
            {
                using (var connection = new OracleConnection(_connectionString))
                {
                    connection.Open();
                    var source = ReadTriggerSource(connection, triggerOwner, triggerName);
                    var mappings = FindSequenceMappings(source, triggerOwner);
                    if (mappings.Count == 0)
                        throw new InvalidOperationException("Không tự xác định được cặp sequence và cột :NEW từ nội dung trigger " + triggerName + ".");

                    var tableOwner = string.IsNullOrEmpty(_owner) ? triggerOwner : _owner;
                    ValidateIdentifier(tableOwner, false);
                    var fullTable = tableOwner + "." + _table;
                    var confirmationLines = new List<string>();
                    foreach (var mapping in mappings)
                        confirmationLines.Add(mapping.Owner + "." + mapping.Sequence + " → " + fullTable + "." + mapping.Column);

                    if (MessageBox.Show(
                        "Đã tìm thấy " + mappings.Count + " sequence cần đồng bộ:\r\n\r\n" +
                        string.Join("\r\n", confirmationLines) + "\r\n\r\n" +
                        "Sau thao tác, mỗi NEXTVAL tiếp theo sẽ lớn hơn giá trị lớn nhất của đúng cột tương ứng.",
                        "Xác nhận đồng bộ sequence",
                        MessageBoxButtons.YesNo,
                        MessageBoxIcon.Warning) != DialogResult.Yes)
                        return;

                    var results = new List<string>();
                    foreach (var mapping in mappings)
                        results.Add(SynchronizeSequence(connection, fullTable, mapping));
                    MessageBox.Show(
                        "Đồng bộ thành công " + mappings.Count + " sequence.\r\n\r\n" + string.Join("\r\n", results),
                        "Hoàn tất",
                        MessageBoxButtons.OK,
                        MessageBoxIcon.Information);
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show(
                    "Không thể đồng bộ sequence. Tài khoản B cần quyền SELECT sequence và ALTER SEQUENCE.\r\n" + ex.Message,
                    "Lỗi đồng bộ sequence",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Error);
            }
            finally { SetBusy(false); }
        }

        private List<DataGridViewRow> GetCheckedRows()
        {
            _grid.EndEdit();
            var rows = new List<DataGridViewRow>();
            foreach (DataGridViewRow row in _grid.Rows)
            {
                var value = row.Cells["SELECT_TRIGGER"].Value;
                if (value != null && value != DBNull.Value && Convert.ToBoolean(value)) rows.Add(row);
            }
            return rows;
        }

        private static List<SequenceMapping> FindSequenceMappings(string source, string defaultOwner)
        {
            var result = new List<SequenceMapping>();
            var keys = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            var sequenceExpression =
                "(?:\"?(?<owner>[A-Z][A-Z0-9_$#]*)\"?\\s*\\.\\s*)?" +
                "\"?(?<sequence>[A-Z][A-Z0-9_$#]*)\"?\\s*\\.\\s*NEXTVAL";
            var columnExpression = ":NEW\\s*\\.\\s*\"?(?<column>[A-Z][A-Z0-9_$#]*)\"?";
            var selectPattern =
                sequenceExpression +
                "[\\s\\S]{0,500}?INTO\\s+:NEW\\s*\\.\\s*\"?(?<column>[A-Z][A-Z0-9_$#]*)\"?";
            var assignmentPattern =
                ":NEW\\s*\\.\\s*\"?(?<column>[A-Z][A-Z0-9_$#]*)\"?\\s*:=\\s*" +
                sequenceExpression;

            // Also support a single SELECT that fills several auto-increment
            // fields: SELECT seq1.NEXTVAL, seq2.NEXTVAL INTO :NEW.id1, :NEW.id2 FROM DUAL.
            foreach (Match select in Regex.Matches(source, "SELECT(?<values>[\\s\\S]*?)INTO(?<columns>[\\s\\S]*?)FROM", RegexOptions.IgnoreCase))
            {
                var sequenceMatches = Regex.Matches(select.Groups["values"].Value, sequenceExpression, RegexOptions.IgnoreCase);
                var columnMatches = Regex.Matches(select.Groups["columns"].Value, columnExpression, RegexOptions.IgnoreCase);
                if (sequenceMatches.Count != columnMatches.Count) continue;
                for (var i = 0; i < sequenceMatches.Count; i++)
                    AddSequenceMapping(result, keys, sequenceMatches[i], columnMatches[i], defaultOwner);
            }

            AddSequenceMappings(result, keys, Regex.Matches(source, selectPattern, RegexOptions.IgnoreCase), defaultOwner);
            AddSequenceMappings(result, keys, Regex.Matches(source, assignmentPattern, RegexOptions.IgnoreCase), defaultOwner);
            return result;
        }

        private static void AddSequenceMappings(List<SequenceMapping> result, HashSet<string> keys, MatchCollection matches, string defaultOwner)
        {
            foreach (Match match in matches)
                AddSequenceMapping(result, keys, match, match, defaultOwner);
        }

        private static void AddSequenceMapping(List<SequenceMapping> result, HashSet<string> keys, Match sequenceMatch, Match columnMatch, string defaultOwner)
        {
            var owner = sequenceMatch.Groups["owner"].Success ? sequenceMatch.Groups["owner"].Value : defaultOwner;
            var sequence = sequenceMatch.Groups["sequence"].Value;
            var column = columnMatch.Groups["column"].Value;
            owner = owner.ToUpperInvariant();
            sequence = sequence.ToUpperInvariant();
            column = column.ToUpperInvariant();
            ValidateIdentifier(owner, false);
            ValidateIdentifier(sequence, false);
            ValidateIdentifier(column, false);
            var key = owner + "." + sequence + "|" + column;
            if (keys.Add(key)) result.Add(new SequenceMapping { Owner = owner, Sequence = sequence, Column = column });
        }

        private static string SynchronizeSequence(OracleConnection connection, string fullTable, SequenceMapping mapping)
        {
            var fullSequence = mapping.Owner + "." + mapping.Sequence;
            var maxId = ExecuteNumber(connection, "SELECT NVL(MAX(" + mapping.Column + "), 0) FROM " + fullTable);
            var currentValue = ExecuteNumber(connection, "SELECT " + fullSequence + ".NEXTVAL FROM DUAL");

            if (currentValue < maxId)
            {
                var step = maxId - currentValue;
                var incrementChanged = false;
                try
                {
                    ExecuteNonQuery(connection, "ALTER SEQUENCE " + fullSequence + " INCREMENT BY " + step);
                    incrementChanged = true;
                    ExecuteNumber(connection, "SELECT " + fullSequence + ".NEXTVAL FROM DUAL");
                }
                finally
                {
                    if (incrementChanged)
                        ExecuteNonQuery(connection, "ALTER SEQUENCE " + fullSequence + " INCREMENT BY 1");
                }
            }

            var nextValue = currentValue < maxId ? maxId + 1 : currentValue + 1;
            return fullSequence + " → " + mapping.Column + ": MAX=" + maxId + ", NEXTVAL=" + nextValue;
        }

        private static string ReadTriggerSource(OracleConnection connection, string owner, string triggerName)
        {
            const string sql = "SELECT TEXT FROM ALL_SOURCE WHERE OWNER = :owner AND NAME = :triggerName AND TYPE = 'TRIGGER' ORDER BY LINE";
            var source = string.Empty;
            using (var command = new OracleCommand(sql, connection))
            {
                command.BindByName = true;
                command.Parameters.Add("owner", OracleDbType.Varchar2).Value = owner;
                command.Parameters.Add("triggerName", OracleDbType.Varchar2).Value = triggerName;
                using (var reader = command.ExecuteReader())
                    while (reader.Read()) source += Convert.ToString(reader.GetValue(0)).TrimEnd('\r', '\n') + Environment.NewLine;
            }
            if (string.IsNullOrWhiteSpace(source))
                throw new InvalidOperationException("Không đọc được nội dung trigger " + triggerName + " từ ALL_SOURCE.");
            return source;
        }

        private static List<string> ExtractSequenceNames(string source)
        {
            var sequences = new List<string>();
            var found = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            const string pattern =
                "(?:\"?(?<owner>[A-Z][A-Z0-9_$#]*)\"?\\s*\\.\\s*)?" +
                "\"?(?<sequence>[A-Z][A-Z0-9_$#]*)\"?\\s*\\.\\s*NEXTVAL";
            foreach (Match match in Regex.Matches(source ?? string.Empty, pattern, RegexOptions.IgnoreCase))
            {
                var name = match.Groups["owner"].Success
                    ? match.Groups["owner"].Value + "." + match.Groups["sequence"].Value
                    : match.Groups["sequence"].Value;
                name = name.ToUpperInvariant();
                if (found.Add(name)) sequences.Add(name);
            }
            return sequences;
        }

        private static long ExecuteNumber(OracleConnection connection, string sql)
        {
            using (var command = new OracleCommand(sql, connection))
                return Convert.ToInt64(command.ExecuteScalar());
        }

        private static void ExecuteNonQuery(OracleConnection connection, string sql)
        {
            using (var command = new OracleCommand(sql, connection)) command.ExecuteNonQuery();
        }

        private void SetBusy(bool busy)
        {
            _enable.Enabled = !busy;
            _disable.Enabled = !busy;
            _syncSequence.Enabled = !busy;
            _refresh.Enabled = !busy;
            UseWaitCursor = busy;
        }

        private static void ValidateIdentifier(string value, bool allowNull)
        {
            if (allowNull && string.IsNullOrEmpty(value)) return;
            if (!Regex.IsMatch(value ?? string.Empty, "^[A-Z][A-Z0-9_$#]*$", RegexOptions.IgnoreCase))
                throw new InvalidOperationException("Tên đối tượng Oracle không hợp lệ: " + value);
        }

        private sealed class TriggerName
        {
            public string Owner;
            public string Name;
        }

        private sealed class SequenceMapping
        {
            public string Owner;
            public string Sequence;
            public string Column;
        }
    }
}
