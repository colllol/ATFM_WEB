'use strict';
// The unified contract replaces the old independently competing width blocks.
const { run } = require('./dayly_grid_layout_contract');
const target = process.argv[2] && !process.argv[2].startsWith('--') ? process.argv[2] : undefined;
run('actions', target);
