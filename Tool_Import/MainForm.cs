using Oracle.ManagedDataAccess.Client;
using Oracle.ManagedDataAccess.Types;
using System;
using System.Collections.Generic;
using System.Data;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Windows.Forms;

namespace OracleTableTransfer
{
    public sealed class MainForm : Form
    {
        private const string SourceConnectionKey = "ORACLE_A_CONNECTION_STRING";
        private const string TargetConnectionKey = "ORACLE_B_CONNECTION_STRING";
        private readonly TextBox _sourceSql = new TextBox();
        private readonly TextBox _targetTable = new TextBox();
        private readonly ComboBox _tables = new ComboBox();
        private readonly NumericUpDown _batchSize = new NumericUpDown();
        private readonly CheckBox _clearTarget = new CheckBox();
        private readonly Button _testSource = new Button();
        private readonly Button _testTarget = new Button();
        private readonly Button _loadTables = new Button();
        private readonly Button _inspect = new Button();
        private readonly Button _manageTriggers = new Button();
        private readonly Button _transfer = new Button();
        private readonly Label _sourceStatus = new Label();
        private readonly Label _targetStatus = new Label();
        private readonly Label _sourceRows = new Label();
        private readonly Label _targetRows = new Label();
        private readonly ProgressBar _progress = new ProgressBar();
        private readonly TextBox _log = new TextBox();
        private Dictionary<string, string> _settings;

        public MainForm()
        {
            Text = "Oracle Table Transfer - A → B";
            StartPosition = FormStartPosition.CenterScreen;
            MinimumSize = new Size(860, 620);
            Size = new Size(980, 700);
            Font = new Font("Segoe UI", 9F);
            BuildUi();
            LoadSettings();
        }

        private void BuildUi()
        {
            var root = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                Padding = new Padding(18),
                ColumnCount = 1,
                RowCount = 5
            };
            root.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            root.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            root.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            root.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            root.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            Controls.Add(root);

            var title = new Label
            {
                AutoSize = true,
                Text = "CHUYỂN DỮ LIỆU MỘT BẢNG ORACLE: A → B",
                Font = new Font("Segoe UI", 14F, FontStyle.Bold),
                ForeColor = Color.FromArgb(35, 102, 156),
                Margin = new Padding(0, 0, 0, 12)
            };
            root.Controls.Add(title, 0, 0);

            var connectionPanel = new TableLayoutPanel { AutoSize = true, Dock = DockStyle.Top, ColumnCount = 2 };
            connectionPanel.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 50));
            connectionPanel.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 50));
            connectionPanel.Controls.Add(CreateConnectionGroup("CƠ SỞ DỮ LIỆU NGUỒN A", _sourceStatus, _testSource), 0, 0);
            connectionPanel.Controls.Add(CreateConnectionGroup("CƠ SỞ DỮ LIỆU ĐÍCH B", _targetStatus, _testTarget), 1, 0);
            root.Controls.Add(connectionPanel, 0, 1);

            var optionGroup = new GroupBox { Text = "Bảng và tùy chọn", Dock = DockStyle.Top, AutoSize = true, Padding = new Padding(12), Margin = new Padding(0, 10, 0, 8) };
            var options = new TableLayoutPanel { AutoSize = true, Dock = DockStyle.Fill, ColumnCount = 6, RowCount = 3 };
            options.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            options.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 55));
            options.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            options.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 45));
            options.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            options.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            options.Controls.Add(new Label { Text = "Câu SELECT nguồn A:", AutoSize = true, Anchor = AnchorStyles.Left }, 0, 0);
            _sourceSql.Dock = DockStyle.Fill;
            _sourceSql.Multiline = true;
            _sourceSql.ScrollBars = ScrollBars.Vertical;
            _sourceSql.Height = 72;
            _sourceSql.Font = new Font("Consolas", 9F);
            _sourceSql.TextChanged += delegate
            {
                var match = Regex.Match(_sourceSql.Text ?? string.Empty, "\\bFROM\\s+([A-Z][A-Z0-9_$#]*(?:\\.[A-Z][A-Z0-9_$#]*)?)", RegexOptions.IgnoreCase);
                if (match.Success) _targetTable.Text = match.Groups[1].Value.ToUpperInvariant();
            };
            _sourceSql.Text = "SELECT * FROM T_SCHEDULE_DAYFLIGHTS" + Environment.NewLine +
                              "WHERE FLIGHTDATE >= DATE '2026-10-01'";
            options.SetColumnSpan(_sourceSql, 4);
            options.Controls.Add(_sourceSql, 1, 0);
            _loadTables.Text = "Nạp danh sách bảng A";
            _loadTables.AutoSize = true;
            _loadTables.Click += async delegate { await LoadTablesAsync(); };
            options.Controls.Add(_loadTables, 5, 0);

            options.Controls.Add(new Label { Text = "Bảng đích B:", AutoSize = true, Anchor = AnchorStyles.Left }, 0, 1);
            _targetTable.Dock = DockStyle.Fill;
            _targetTable.CharacterCasing = CharacterCasing.Upper;
            _targetTable.Text = "T_SCHEDULE_DAYFLIGHTS";
            options.Controls.Add(_targetTable, 1, 1);
            options.Controls.Add(new Label { Text = "Chọn nhanh bảng A:", AutoSize = true, Anchor = AnchorStyles.Left }, 2, 1);
            _tables.Dock = DockStyle.Fill;
            _tables.DropDownStyle = ComboBoxStyle.DropDown;
            _tables.SelectedIndexChanged += delegate
            {
                if (_tables.SelectedItem == null) return;
                var table = _tables.SelectedItem.ToString();
                _sourceSql.Text = "SELECT * FROM " + table;
                _targetTable.Text = table;
            };
            options.Controls.Add(_tables, 3, 1);
            _inspect.Text = "Kiểm tra cấu trúc";
            _inspect.AutoSize = true;
            _inspect.Click += async delegate { await InspectAsync(); };
            options.Controls.Add(_inspect, 4, 1);
            _manageTriggers.Text = "Trigger B";
            _manageTriggers.AutoSize = true;
            _manageTriggers.Click += delegate { ShowTargetTriggers(); };
            options.Controls.Add(_manageTriggers, 5, 1);

            options.Controls.Add(new Label { Text = "Số dòng/lô:", AutoSize = true, Anchor = AnchorStyles.Left }, 0, 2);
            _batchSize.Minimum = 100;
            _batchSize.Maximum = 100000;
            _batchSize.Increment = 100;
            _batchSize.Value = 1000;
            _batchSize.Width = 110;
            _batchSize.Anchor = AnchorStyles.Left;
            options.Controls.Add(_batchSize, 1, 2);
            _clearTarget.Text = "Xóa dữ liệu ở B theo điều kiện SELECT trước khi chép";
            _clearTarget.AutoSize = true;
            _clearTarget.ForeColor = Color.Maroon;
            options.SetColumnSpan(_clearTarget, 3);
            options.Controls.Add(_clearTarget, 2, 2);
            _transfer.Text = "CHUYỂN DỮ LIỆU A → B";
            _transfer.AutoSize = true;
            _transfer.BackColor = Color.FromArgb(40, 130, 70);
            _transfer.ForeColor = Color.White;
            _transfer.FlatStyle = FlatStyle.Flat;
            _transfer.Click += async delegate { await TransferAsync(); };
            options.Controls.Add(_transfer, 5, 2);
            optionGroup.Controls.Add(options);
            root.Controls.Add(optionGroup, 0, 2);

            var statusGroup = new GroupBox { Text = "Kết quả kiểm tra", Dock = DockStyle.Top, AutoSize = true, Padding = new Padding(12), Margin = new Padding(0, 0, 0, 8) };
            var status = new TableLayoutPanel { AutoSize = true, Dock = DockStyle.Fill, ColumnCount = 4 };
            status.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            status.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 50));
            status.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            status.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 50));
            status.Controls.Add(new Label { Text = "Bản ghi A cần đẩy:", AutoSize = true }, 0, 0);
            _sourceRows.AutoSize = true; _sourceRows.Text = "Chưa kiểm tra"; status.Controls.Add(_sourceRows, 1, 0);
            status.Controls.Add(new Label { Text = "Bản ghi B cần xóa:", AutoSize = true }, 2, 0);
            _targetRows.AutoSize = true; _targetRows.Text = "Chưa kiểm tra"; status.Controls.Add(_targetRows, 3, 0);
            _progress.Dock = DockStyle.Fill;
            _progress.Style = ProgressBarStyle.Continuous;
            status.SetColumnSpan(_progress, 4);
            status.Controls.Add(_progress, 0, 1);
            statusGroup.Controls.Add(status);
            root.Controls.Add(statusGroup, 0, 3);

            var logGroup = new GroupBox { Text = "Nhật ký thực hiện", Dock = DockStyle.Fill, Padding = new Padding(10) };
            _log.Dock = DockStyle.Fill;
            _log.Multiline = true;
            _log.ReadOnly = true;
            _log.ScrollBars = ScrollBars.Vertical;
            _log.BackColor = Color.White;
            _log.Font = new Font("Consolas", 9F);
            logGroup.Controls.Add(_log);
            root.Controls.Add(logGroup, 0, 4);
        }

        private Control CreateConnectionGroup(string title, Label status, Button testButton)
        {
            var group = new GroupBox { Text = title, Dock = DockStyle.Fill, Padding = new Padding(12), Margin = new Padding(0, 0, 8, 0), AutoSize = true };
            var panel = new FlowLayoutPanel { Dock = DockStyle.Fill, AutoSize = true, FlowDirection = FlowDirection.LeftToRight };
            status.AutoSize = true;
            status.Text = "Đọc từ file .env";
            status.ForeColor = Color.DimGray;
            testButton.Text = "Kiểm tra kết nối";
            testButton.AutoSize = true;
            testButton.Margin = new Padding(16, 0, 0, 0);
            testButton.Click += async delegate
            {
                bool source = ReferenceEquals(testButton, _testSource);
                await TestConnectionAsync(source);
            };
            panel.Controls.Add(status);
            panel.Controls.Add(testButton);
            group.Controls.Add(panel);
            return group;
        }

        private void LoadSettings()
        {
            try
            {
                var path = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, ".env");
                _settings = EnvFile.Read(path);
                var batch = GetSetting("BATCH_SIZE");
                decimal parsed;
                if (decimal.TryParse(batch, out parsed) && parsed >= _batchSize.Minimum && parsed <= _batchSize.Maximum)
                    _batchSize.Value = parsed;
                Log(File.Exists(path) ? "Đã đọc cấu hình .env." : "Chưa tìm thấy .env. Hãy sao chép .env.example thành .env và điền thông tin kết nối.");
            }
            catch (Exception ex)
            {
                _settings = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
                Log("Không thể đọc .env: " + ex.Message);
            }
        }

        private async Task TestConnectionAsync(bool source)
        {
            SetBusy(true);
            try
            {
                var name = source ? "A" : "B";
                await Task.Run(() => TestConnection(GetConnectionString(source)));
                var label = source ? _sourceStatus : _targetStatus;
                label.Text = "Kết nối " + name + " thành công";
                label.ForeColor = Color.ForestGreen;
                Log("Kết nối cơ sở dữ liệu " + name + " thành công.");
            }
            catch (Exception ex)
            {
                var label = source ? _sourceStatus : _targetStatus;
                label.Text = "Kết nối thất bại";
                label.ForeColor = Color.Firebrick;
                Log("Kết nối thất bại: " + FriendlyError(ex));
            }
            finally { SetBusy(false); }
        }

        private async Task LoadTablesAsync()
        {
            SetBusy(true);
            try
            {
                var tables = await Task.Run(() => GetTables(GetConnectionString(true)));
                _tables.BeginUpdate();
                _tables.Items.Clear();
                _tables.Items.AddRange(tables.Cast<object>().ToArray());
                _tables.EndUpdate();
                Log("Đã nạp " + tables.Count + " bảng từ A.");
            }
            catch (Exception ex) { ShowError("Không thể nạp danh sách bảng", ex); }
            finally { SetBusy(false); }
        }

        private async Task InspectAsync()
        {
            string sourceSql;
            string table;
            if (!TryGetTransferDefinition(out sourceSql, out table)) return;
            SetBusy(true);
            try
            {
                var result = await Task.Run(() => Inspect(sourceSql, table));
                _sourceRows.Text = result.SourceRows.ToString("N0");
                _targetRows.Text = result.TargetRows.ToString("N0");
                Log(result.StructureNote);
                Log("Cần đẩy từ A=" + result.SourceRows.ToString("N0") + "; cần xóa tại B=" + result.TargetRows.ToString("N0") + " dòng theo cùng điều kiện SELECT.");
            }
            catch (Exception ex) { ShowError("Kiểm tra cấu trúc thất bại", ex); }
            finally { SetBusy(false); }
        }

        private async Task TransferAsync()
        {
            string sourceSql;
            string table;
            if (!TryGetTransferDefinition(out sourceSql, out table)) return;
            if (_clearTarget.Checked && MessageBox.Show("Các bản ghi của bảng " + table + " tại B thỏa cùng điều kiện WHERE trong câu SELECT sẽ bị xóa trước khi chép. Nếu câu SELECT không có WHERE thì toàn bộ bảng B sẽ bị xóa. Bạn có chắc chắn?", "Xác nhận xóa dữ liệu B", MessageBoxButtons.YesNo, MessageBoxIcon.Warning) != DialogResult.Yes)
                return;

            SetBusy(true);
            _progress.Value = 0;
            try
            {
                var result = await Task.Run(() => Transfer(sourceSql, table, _clearTarget.Checked, (int)_batchSize.Value));
                _sourceRows.Text = result.SourceRows.ToString("N0");
                _targetRows.Text = result.TargetRows.ToString("N0");
                _progress.Value = 100;
                if (!string.IsNullOrWhiteSpace(result.StructureNote)) Log(result.StructureNote);
                Log("Hoàn tất: đã chép " + result.CopiedRows.ToString("N0") + " dòng từ A sang B.");
                MessageBox.Show("Đã chuyển " + result.CopiedRows.ToString("N0") + " dòng dữ liệu.", "Thành công", MessageBoxButtons.OK, MessageBoxIcon.Information);
            }
            catch (Exception ex) { ShowError("Chuyển dữ liệu thất bại", ex); }
            finally { SetBusy(false); }
        }

        private void ShowTargetTriggers()
        {
            string sourceSql;
            string table;
            if (!TryGetTransferDefinition(out sourceSql, out table)) return;
            try
            {
                using (var dialog = new TriggerDialog(GetConnectionString(false), table))
                    dialog.ShowDialog(this);
            }
            catch (Exception ex)
            {
                ShowError("Không thể mở danh sách trigger của B", ex);
            }
        }

        private InspectionResult Inspect(string sourceSql, string table)
        {
            var sourceConnection = GetConnectionString(true);
            var targetConnection = GetConnectionString(false);
            var sourceColumns = GetColumns(sourceConnection, GetSourceTableName(sourceSql));
            var targetColumns = GetColumns(targetConnection, table);
            var targetSql = BuildTargetQuery(sourceSql, table);
            return new InspectionResult
            {
                SourceRows = CountQueryRows(sourceConnection, sourceSql),
                TargetRows = CountQueryRows(targetConnection, targetSql),
                StructureNote = DescribeStructure(table, sourceColumns, targetColumns)
            };
        }

        private InspectionResult Transfer(string sourceSql, string table, bool clearTarget, int batchSize)
        {
            var sourceConnection = GetConnectionString(true);
            var targetConnection = GetConnectionString(false);
            var sourceColumns = GetColumns(sourceConnection, GetSourceTableName(sourceSql));
            var targetColumns = GetColumns(targetConnection, table);
            EnsureSourceColumnsCanBeCopied(table, sourceColumns, targetColumns);
            var structureNote = DescribeStructure(table, sourceColumns, targetColumns);
            var sourceRows = CountQueryRows(sourceConnection, sourceSql);
            var targetSql = BuildTargetQuery(sourceSql, table);
            var copied = 0L;

            using (var source = new OracleConnection(sourceConnection))
            using (var target = new OracleConnection(targetConnection))
            {
                source.Open();
                target.Open();
                using (var transaction = target.BeginTransaction())
                {
                    try
                    {
                        if (clearTarget)
                        {
                            using (var delete = new OracleCommand(BuildTargetDelete(sourceSql, table), target))
                            {
                                delete.Transaction = transaction;
                                delete.ExecuteNonQuery();
                            }
                        }

                        using (var command = new OracleCommand(sourceSql, source))
                        using (var reader = command.ExecuteReader())
                        {
                            var rows = new List<object[]>();
                            while (reader.Read())
                            {
                                var values = new object[reader.FieldCount];
                                reader.GetValues(values);
                                for (var i = 0; i < values.Length; i++) values[i] = PrepareValue(values[i]);
                                rows.Add(values);
                                if (rows.Count < batchSize) continue;
                                InsertBatch(target, transaction, table, sourceColumns, rows);
                                copied += rows.Count;
                                rows.Clear();
                                BeginInvoke(new Action(() => UpdateProgress(copied, sourceRows)));
                            }
                            if (rows.Count > 0)
                            {
                                InsertBatch(target, transaction, table, sourceColumns, rows);
                                copied += rows.Count;
                                BeginInvoke(new Action(() => UpdateProgress(copied, sourceRows)));
                            }
                        }
                        transaction.Commit();
                    }
                    catch
                    {
                        transaction.Rollback();
                        throw;
                    }
                }
            }
            var targetRows = CountQueryRows(targetConnection, targetSql);
            return new InspectionResult
            {
                SourceRows = sourceRows,
                TargetRows = targetRows,
                CopiedRows = copied == 0 ? sourceRows : copied,
                StructureNote = structureNote
            };
        }

        private void UpdateProgress(long copied, long total)
        {
            var value = total <= 0 ? 100 : (int)Math.Min(99, copied * 100 / total);
            _progress.Value = Math.Max(0, value);
        }

        private static void InsertBatch(OracleConnection target, OracleTransaction transaction, string table, IList<ColumnInfo> columns, IList<object[]> rows)
        {
            var names = string.Join(", ", columns.Select(c => c.Name));
            var values = string.Join(", ", columns.Select((c, i) => ":p" + i));
            using (var command = new OracleCommand("INSERT INTO " + table + " (" + names + ") VALUES (" + values + ")", target))
            {
                command.Transaction = transaction;
                command.BindByName = true;
                command.ArrayBindCount = rows.Count;
                for (var columnIndex = 0; columnIndex < columns.Count; columnIndex++)
                {
                    var parameter = new OracleParameter("p" + columnIndex, GetOracleDbType(columns[columnIndex].Type));
                    var valuesForColumn = new object[rows.Count];
                    for (var rowIndex = 0; rowIndex < rows.Count; rowIndex++)
                        valuesForColumn[rowIndex] = rows[rowIndex][columnIndex] ?? DBNull.Value;
                    parameter.Value = valuesForColumn;
                    command.Parameters.Add(parameter);
                }
                command.ExecuteNonQuery();
            }
        }

        private static object PrepareValue(object value)
        {
            if (value == null || value == DBNull.Value) return DBNull.Value;
            var clob = value as OracleClob;
            if (clob != null) return clob.Value;
            var blob = value as OracleBlob;
            if (blob != null) return blob.Value;
            return value;
        }

        private static OracleDbType GetOracleDbType(string dataType)
        {
            switch ((dataType ?? string.Empty).ToUpperInvariant())
            {
                case "VARCHAR2": return OracleDbType.Varchar2;
                case "NVARCHAR2": return OracleDbType.NVarchar2;
                case "CHAR": return OracleDbType.Char;
                case "NCHAR": return OracleDbType.NChar;
                case "NUMBER": return OracleDbType.Decimal;
                case "FLOAT": return OracleDbType.Double;
                case "BINARY_FLOAT": return OracleDbType.Single;
                case "BINARY_DOUBLE": return OracleDbType.Double;
                case "DATE": return OracleDbType.Date;
                case "TIMESTAMP": return OracleDbType.TimeStamp;
                case "TIMESTAMP WITH TIME ZONE": return OracleDbType.TimeStampTZ;
                case "TIMESTAMP WITH LOCAL TIME ZONE": return OracleDbType.TimeStampLTZ;
                case "CLOB": return OracleDbType.Clob;
                case "NCLOB": return OracleDbType.NClob;
                case "BLOB": return OracleDbType.Blob;
                case "RAW": return OracleDbType.Raw;
                case "LONG RAW": return OracleDbType.LongRaw;
                case "LONG": return OracleDbType.Long;
                default: return OracleDbType.Varchar2;
            }
        }

        private static List<ColumnInfo> GetColumns(string connectionString, string table)
        {
            var name = SplitTableName(table);
            const string sql = "SELECT COLUMN_NAME, DATA_TYPE, DATA_LENGTH, DATA_PRECISION, DATA_SCALE, NULLABLE " +
                               "FROM ALL_TAB_COLUMNS WHERE OWNER = NVL(:owner, SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA')) " +
                               "AND TABLE_NAME = :tableName ORDER BY COLUMN_ID";
            var result = new List<ColumnInfo>();
            using (var connection = new OracleConnection(connectionString))
            using (var command = new OracleCommand(sql, connection))
            {
                connection.Open();
                command.Parameters.Add("owner", OracleDbType.Varchar2).Value = (object)name.Owner ?? DBNull.Value;
                command.Parameters.Add("tableName", OracleDbType.Varchar2).Value = name.Table;
                using (var reader = command.ExecuteReader())
                {
                    while (reader.Read())
                    {
                        result.Add(new ColumnInfo
                        {
                            Name = reader.GetString(0),
                            Type = reader.GetString(1),
                            Length = reader.IsDBNull(2) ? 0 : Convert.ToInt32(reader.GetValue(2)),
                            Precision = reader.IsDBNull(3) ? 0 : Convert.ToInt32(reader.GetValue(3)),
                            Scale = reader.IsDBNull(4) ? 0 : Convert.ToInt32(reader.GetValue(4)),
                            Nullable = reader.GetString(5)
                        });
                    }
                }
            }
            if (result.Count == 0) throw new InvalidOperationException("Không tìm thấy bảng " + table + " hoặc tài khoản không có quyền đọc cấu trúc bảng.");
            return result;
        }

        private static void EnsureSourceColumnsCanBeCopied(string table, List<ColumnInfo> source, List<ColumnInfo> target)
        {
            foreach (var sourceColumn in source)
            {
                var targetColumn = target.Find(c => string.Equals(c.Name, sourceColumn.Name, StringComparison.OrdinalIgnoreCase));
                if (targetColumn == null)
                    throw new InvalidOperationException("Không thể chuyển vì cột " + sourceColumn.Name + " của A không tồn tại trong bảng " + table + " tại B.");
                if (!sourceColumn.CanCopyTo(targetColumn))
                    throw new InvalidOperationException("Không thể chuyển vì kiểu cột " + sourceColumn.Name + " khác nhau: A=" + sourceColumn + "; B=" + targetColumn + ".");
            }
        }

        private static string DescribeStructure(string table, List<ColumnInfo> source, List<ColumnInfo> target)
        {
            var differences = new List<string>();
            foreach (var sourceColumn in source)
            {
                var targetColumn = target.Find(c => string.Equals(c.Name, sourceColumn.Name, StringComparison.OrdinalIgnoreCase));
                if (targetColumn == null)
                    differences.Add("B thiếu cột " + sourceColumn.Name);
                else if (!sourceColumn.HasSameDefinition(targetColumn))
                {
                    if (sourceColumn.CanCopyTo(targetColumn))
                        differences.Add("khác độ dài " + sourceColumn.Name + " (A=" + sourceColumn + ", B=" + targetColumn + ", vẫn cho phép chuyển)");
                    else
                        differences.Add("không tương thích " + sourceColumn.Name + " (A=" + sourceColumn + ", B=" + targetColumn + ")");
                }
            }
            foreach (var targetColumn in target)
            {
                if (source.Find(c => string.Equals(c.Name, targetColumn.Name, StringComparison.OrdinalIgnoreCase)) == null)
                    differences.Add("B có thêm cột " + targetColumn.Name + " " + targetColumn.Type + (targetColumn.Nullable == "Y" ? " NULL" : " NOT NULL"));
            }
            return differences.Count == 0
                ? "Cấu trúc bảng " + table + " giống nhau."
                : "Cảnh báo cấu trúc bảng " + table + ": " + string.Join("; ", differences) + ". Khi chuyển, tool chỉ insert các cột có trong A.";
        }

        private static List<string> GetTables(string connectionString)
        {
            var result = new List<string>();
            const string sql = "SELECT TABLE_NAME FROM USER_TABLES ORDER BY TABLE_NAME";
            using (var connection = new OracleConnection(connectionString))
            using (var command = new OracleCommand(sql, connection))
            {
                connection.Open();
                using (var reader = command.ExecuteReader()) while (reader.Read()) result.Add(reader.GetString(0));
            }
            return result;
        }

        private static long CountRows(string connectionString, string table)
        {
            using (var connection = new OracleConnection(connectionString))
            using (var command = new OracleCommand("SELECT COUNT(*) FROM " + table, connection))
            {
                connection.Open();
                return Convert.ToInt64(command.ExecuteScalar());
            }
        }

        private static long CountQueryRows(string connectionString, string sourceSql)
        {
            using (var connection = new OracleConnection(connectionString))
            using (var command = new OracleCommand("SELECT COUNT(*) FROM (" + sourceSql + ") SOURCE_QUERY", connection))
            {
                connection.Open();
                return Convert.ToInt64(command.ExecuteScalar());
            }
        }

        private static string BuildTargetQuery(string sourceSql, string targetTable)
        {
            var match = Regex.Match(
                sourceSql,
                "^(?<prefix>\\s*SELECT\\s+\\*\\s+FROM\\s+)[A-Z][A-Z0-9_$#]*(?:\\.[A-Z][A-Z0-9_$#]*)?",
                RegexOptions.IgnoreCase);
            if (!match.Success) throw new InvalidOperationException("Không thể tạo câu SELECT cho dữ liệu đích B.");
            return match.Groups["prefix"].Value + targetTable + sourceSql.Substring(match.Length);
        }

        private static string BuildTargetDelete(string sourceSql, string targetTable)
        {
            var targetSql = BuildTargetQuery(sourceSql, targetTable);
            var fromMatch = Regex.Match(
                targetSql,
                "^\\s*SELECT\\s+\\*\\s+FROM\\s+[A-Z][A-Z0-9_$#]*(?:\\.[A-Z][A-Z0-9_$#]*)?",
                RegexOptions.IgnoreCase);
            var condition = targetSql.Substring(fromMatch.Length);
            condition = Regex.Replace(condition, "\\s+ORDER\\s+BY[\\s\\S]*$", string.Empty, RegexOptions.IgnoreCase).Trim();
            if (condition.Length > 0 && !Regex.IsMatch(condition, "^WHERE\\s+", RegexOptions.IgnoreCase))
                throw new InvalidOperationException("Để tự động xóa dữ liệu B, sau tên bảng chỉ được sử dụng mệnh đề WHERE.");
            return "DELETE FROM " + targetTable + (condition.Length == 0 ? string.Empty : " " + condition);
        }

        private static void TestConnection(string connectionString)
        {
            using (var connection = new OracleConnection(connectionString))
            using (var command = new OracleCommand("SELECT 1 FROM DUAL", connection))
            {
                connection.Open();
                command.ExecuteScalar();
            }
        }

        private bool TryGetTransferDefinition(out string sourceSql, out string table)
        {
            sourceSql = (_sourceSql.Text ?? string.Empty).Trim();
            if (sourceSql.EndsWith(";")) sourceSql = sourceSql.Substring(0, sourceSql.Length - 1).TrimEnd();
            if (!Regex.IsMatch(sourceSql, "^SELECT\\s+\\*\\s+FROM\\s+", RegexOptions.IgnoreCase)
                || sourceSql.IndexOf(';') >= 0)
            {
                table = null;
                MessageBox.Show("Câu lệnh phải có dạng SELECT * FROM TEN_BANG ... và không chứa nhiều câu SQL.", "Câu SQL không hợp lệ", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return false;
            }

            var fromMatch = Regex.Match(sourceSql, "\\bFROM\\s+([A-Z][A-Z0-9_$#]*(?:\\.[A-Z][A-Z0-9_$#]*)?)", RegexOptions.IgnoreCase);
            var detectedTable = fromMatch.Success ? fromMatch.Groups[1].Value.ToUpperInvariant() : string.Empty;
            table = (_targetTable.Text ?? string.Empty).Trim().ToUpperInvariant();
            if (table.Length == 0)
            {
                table = detectedTable;
                _targetTable.Text = table;
            }
            if (!Regex.IsMatch(table, "^[A-Z][A-Z0-9_$#]*(\\.[A-Z][A-Z0-9_$#]*)?$"))
            {
                MessageBox.Show("Không xác định được bảng đích B. Hãy nhập tên bảng đích, ví dụ T_SCHEDULE_DAYFLIGHTS.", "Tên bảng đích không hợp lệ", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return false;
            }
            return true;
        }

        private static string GetSourceTableName(string sourceSql)
        {
            var match = Regex.Match(sourceSql, "\\bFROM\\s+([A-Z][A-Z0-9_$#]*(?:\\.[A-Z][A-Z0-9_$#]*)?)", RegexOptions.IgnoreCase);
            if (!match.Success) throw new InvalidOperationException("Không xác định được tên bảng nguồn trong câu SELECT.");
            return match.Groups[1].Value.ToUpperInvariant();
        }

        private static TableName SplitTableName(string table)
        {
            var names = table.Split('.');
            return names.Length == 2 ? new TableName { Owner = names[0], Table = names[1] } : new TableName { Owner = null, Table = names[0] };
        }

        private string GetConnectionString(bool source)
        {
            var prefix = source ? "ORACLE_A_" : "ORACLE_B_";
            var host = GetSetting(prefix + "HOST");
            var port = GetSetting(prefix + "PORT");
            var service = GetSetting(prefix + "SERVICE_NAME");
            var user = GetSetting(prefix + "USER");
            var password = GetSetting(prefix + "PASSWORD");

            // Accept the unprefixed variables of an existing single-database
            // application as fallback settings for source A.
            if (source)
            {
                host = FirstValue(host, GetSetting("ORACLE_HOST"));
                port = FirstValue(port, GetSetting("ORACLE_PORT"));
                service = FirstValue(service, GetSetting("ORACLE_SERVICE_NAME"));
                user = FirstValue(user, GetSetting("ORACLE_USER"));
                password = FirstValue(password, GetSetting("ORACLE_PASSWORD"));
            }

            if (!string.IsNullOrWhiteSpace(host))
            {
                if (string.IsNullOrWhiteSpace(port)) port = "1521";
                if (string.IsNullOrWhiteSpace(service) || string.IsNullOrWhiteSpace(user) || string.IsNullOrWhiteSpace(password))
                    throw new InvalidOperationException("Thiếu SERVICE_NAME, USER hoặc PASSWORD cho kết nối " + (source ? "A" : "B") + " trong file .env.");
                ValidateConnectionPart(host, "HOST");
                ValidateConnectionPart(port, "PORT");
                ValidateConnectionPart(service, "SERVICE_NAME");
                return BuildOracleConnectionString(user, password, host, port, service);
            }

            var value = GetSetting(source ? SourceConnectionKey : TargetConnectionKey);
            if (string.IsNullOrWhiteSpace(value))
                throw new InvalidOperationException("Thiếu cấu hình kết nối Oracle " + (source ? "A" : "B") + " trong file .env.");
            return NormalizeEasyConnect(value);
        }

        private static string FirstValue(string first, string second)
        {
            return string.IsNullOrWhiteSpace(first) ? second : first;
        }

        private static void ValidateConnectionPart(string value, string name)
        {
            if (!Regex.IsMatch(value ?? string.Empty, "^[A-Z0-9._-]+$", RegexOptions.IgnoreCase))
                throw new InvalidOperationException(name + " trong .env chứa ký tự không hợp lệ.");
        }

        private static string BuildOracleConnectionString(string user, string password, string host, string port, string service)
        {
            var descriptor = BuildOracleDataSource(host, port, service);
            var builder = new OracleConnectionStringBuilder
            {
                UserID = user.Trim(),
                Password = password,
                DataSource = descriptor,
                ConnectionTimeout = 60
            };
            return builder.ConnectionString;
        }

        private static string BuildOracleDataSource(string host, string port, string service)
        {
            return "(DESCRIPTION=(ADDRESS=(PROTOCOL=TCP)(HOST=" + host.Trim() + ")(PORT=" + port.Trim() + "))" +
                   "(CONNECT_DATA=(SERVICE_NAME=" + service.Trim() + ")))";
        }

        private static string NormalizeEasyConnect(string connectionString)
        {
            var builder = new OracleConnectionStringBuilder(connectionString);
            var dataSource = builder.DataSource ?? string.Empty;
            var easy = Regex.Match(
                dataSource,
                "^(?<slashes>//)?(?<host>[A-Z0-9._-]+):(?<port>[0-9]+)/(?<service>[A-Z0-9._-]+)$",
                RegexOptions.IgnoreCase);
            var descriptor = Regex.Match(
                dataSource,
                "HOST\\s*=\\s*(?<host>[A-Z0-9._-]+)[\\s\\S]*?PORT\\s*=\\s*(?<port>[0-9]+)[\\s\\S]*?SERVICE_NAME\\s*=\\s*(?<service>[A-Z0-9._-]+)",
                RegexOptions.IgnoreCase);
            var endpoint = easy.Success ? easy : descriptor;
            if (endpoint.Success)
                builder.DataSource = BuildOracleDataSource(endpoint.Groups["host"].Value, endpoint.Groups["port"].Value, endpoint.Groups["service"].Value);
            if (builder.ConnectionTimeout < 60) builder.ConnectionTimeout = 60;
            return builder.ConnectionString;
        }

        private string GetSetting(string key) { return _settings != null && _settings.ContainsKey(key) ? _settings[key] : null; }
        private void SetBusy(bool busy) { _testSource.Enabled = !busy; _testTarget.Enabled = !busy; _loadTables.Enabled = !busy; _inspect.Enabled = !busy; _manageTriggers.Enabled = !busy; _transfer.Enabled = !busy; UseWaitCursor = busy; }
        private void Log(string message) { _log.AppendText("[" + DateTime.Now.ToString("HH:mm:ss") + "] " + message + Environment.NewLine); }
        private void ShowError(string title, Exception ex) { var message = FriendlyError(ex); Log(title + ": " + message); MessageBox.Show(message, title, MessageBoxButtons.OK, MessageBoxIcon.Error); }
        private static string FriendlyError(Exception ex)
        {
            var oracle = ex as OracleException;
            if (oracle != null) return "Oracle " + oracle.Number + ": " + oracle.Message;
            return ex.Message + (ex.InnerException == null ? string.Empty : " | " + ex.InnerException.Message);
        }

        private sealed class InspectionResult { public long SourceRows; public long TargetRows; public long CopiedRows; public string StructureNote; }
        private sealed class TableName { public string Owner; public string Table; }
        private sealed class ColumnInfo
        {
            public string Name; public string Type; public int Length; public int Precision; public int Scale; public string Nullable;
            public bool HasSameDefinition(ColumnInfo other)
            {
                return other != null && Type == other.Type &&
                       (Type == "NUMBER" ? Precision == other.Precision && Scale == other.Scale : Length == other.Length);
            }
            public bool CanCopyTo(ColumnInfo other)
            {
                if (other == null || !string.Equals(Type, other.Type, StringComparison.OrdinalIgnoreCase)) return false;
                if (IsLengthBasedType(Type)) return other.Length >= Length;
                return HasSameDefinition(other);
            }
            private static bool IsLengthBasedType(string type)
            {
                switch ((type ?? string.Empty).ToUpperInvariant())
                {
                    case "VARCHAR2":
                    case "NVARCHAR2":
                    case "CHAR":
                    case "NCHAR":
                    case "RAW":
                        return true;
                    default:
                        return false;
                }
            }
            public override string ToString() { return Name + " " + Type + "(" + Length + ")"; }
        }
    }

    internal static class EnvFile
    {
        public static Dictionary<string, string> Read(string path)
        {
            var values = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            if (!File.Exists(path)) return values;
            foreach (var raw in File.ReadAllLines(path))
            {
                var line = raw.Trim();
                if (line.Length == 0 || line.StartsWith("#")) continue;
                var separator = line.IndexOf('=');
                if (separator <= 0) continue;
                var key = line.Substring(0, separator).Trim();
                var value = line.Substring(separator + 1).Trim().Trim('"');
                values[key] = value;
            }
            return values;
        }
    }
}
