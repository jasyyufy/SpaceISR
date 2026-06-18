function data = read_pass_csv(filepath)
% READ_PASS_CSV  读取过境详情 CSV，返回按地面点编号索引的 struct
%
% 解析两种仿真（MATLAB / STK）输出的统一格式 CSV 文件。
% 时间列格式：'yyyy-MM-dd HH:mm:ss'，解析不依赖系统 locale。
%
% 输入：
%   filepath (1,:) char|string — CSV 文件路径（绝对路径或相对于当前工作目录）
%
% 输出：
%   data (1,1) struct — 以地面点编号为字段名的 struct
%                       data.(pt_key) = [N×2] double
%                       每行 [start_s, stop_s]（datenum×86400 秒，绝对时刻）
%
% CSV 列格式（两种仿真通用）：
%   地面点编号, 地面点名称, 纬度N, 经度E, 窗口序号, 起始时间, 结束时间, 时长(s)

arguments (Input)
    filepath (1,:) {mustBeText}
end

arguments (Output)
    data (1,1) struct
end

data = struct();

abs_path = char(filepath);
if ~java.io.File(abs_path).isAbsolute()
    abs_path = fullfile(pwd, abs_path);
end

fid = fopen(abs_path, 'r', 'n', 'UTF-8');
if fid == -1
    error('read_pass_csv:fileNotFound', ...
          '无法打开文件，请检查路径是否正确。\n  传入路径：%s\n  解析路径：%s\n  当前目录：%s', ...
          filepath, abs_path, pwd);
end

header_found = false;
col_id    = 1;
col_start = 6;
col_end   = 7;

while ~feof(fid)
    raw = fgetl(fid);
    if ~ischar(raw), break; end
    line = strtrim(raw);
    if isempty(line) || startsWith(line, '='), continue; end

    % 识别表头行
    if contains(line, '起始时间') && contains(line, '结束时间')
        cols      = strtrim(strsplit(line, ','));
        id_idx    = find(strcmp(cols, '地面点编号'), 1);
        start_idx = find(strcmp(cols, '起始时间'),   1);
        end_idx   = find(strcmp(cols, '结束时间'),   1);
        if ~isempty(id_idx),    col_id    = id_idx;    end
        if ~isempty(start_idx), col_start = start_idx; end
        if ~isempty(end_idx),   col_end   = end_idx;   end
        header_found = true;
        continue;
    end

    if ~header_found, continue; end

    parts = strsplit(line, ',');
    if numel(parts) < max([col_id, col_start, col_end]), continue; end

    pt_key    = to_fieldname(strtrim(parts{col_id}));
    t_start_s = parse_datetime_s(strtrim(parts{col_start}));
    t_end_s   = parse_datetime_s(strtrim(parts{col_end}));

    if isnan(t_start_s) || isnan(t_end_s), continue; end

    if ~isfield(data, pt_key)
        data.(pt_key) = zeros(0, 2);
    end
    data.(pt_key)(end+1, :) = [t_start_s, t_end_s];
end
fclose(fid);
end


% ── 内部辅助函数 ─────────────────────────────────────────────────────────

function s = parse_datetime_s(dt_str)
% 将 'yyyy-MM-dd HH:mm:ss' 解析为 datenum×86400 秒，不依赖 locale

arguments (Input)
    dt_str (1,:) char
end

arguments (Output)
    s (1,1) double
end

v = sscanf(dt_str, '%d-%d-%d %d:%d:%d');
if numel(v) < 6
    s = NaN;
    return;
end
s = datenum(v(1), v(2), v(3), v(4), v(5), v(6)) * 86400;
end


function key = to_fieldname(str)
% 将字符串转为合法 MATLAB struct 字段名

arguments (Input)
    str (1,:) char
end

arguments (Output)
    key (1,:) char
end

key = regexprep(str, '[^a-zA-Z0-9_]', '_');
if isempty(key) || ~isstrprop(key(1), 'alpha')
    key = ['P_', key];
end
end
