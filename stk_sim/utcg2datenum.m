function dn = utcg2datenum(utcg_str)
% UTCG2DATENUM  将 STK UTCG 格式时间字符串转为 MATLAB datenum
%
% STK 12 UTCG 格式：'21 Mar 2024 00:00:00.000'
%   - 日 月缩写 年 时:分:秒[.毫秒]
%   - 月份缩写：Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec
%   - 毫秒可选，分隔符为句点
%
% 修复说明：
%   datetime('InputFormat') 对 locale、大小写、毫秒位数敏感，
%   改用 datevec + 手动解析，兼容所有 STK 12 输出格式。
%
% 输入：
%   utcg_str — char 或 string，STK UTCG 时间字符串
% 输出：
%   dn       — (1×1) double，MATLAB datenum（天）

arguments
    utcg_str
end

% 统一转为 char，去首尾空格
s = strtrim(char(utcg_str));

% 月份映射表（不区分大小写）
months = {'Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'};

% 正则解析：'DD Mon YYYY HH:MM:SS[.FFF]'
tok = regexp(s, ...
    '^(\d{1,2})\s+([A-Za-z]{3})\s+(\d{4})\s+(\d{2}):(\d{2}):(\d{2})(\.\d+)?$', ...
    'tokens');

if isempty(tok)
    error('utcg2datenum:ParseFailed', ...
          '无法解析 UTCG 字符串："%s"\n期望格式："DD Mon YYYY HH:MM:SS.FFF"', s);
end

t = tok{1};
day  = str2double(t{1});
mon  = find(strcmpi(t{2}, months));
yr   = str2double(t{3});
hr   = str2double(t{4});
mn   = str2double(t{5});
sec  = str2double(t{6});
frac = 0;
if numel(t) >= 7 && ~isempty(t{7})
    frac = str2double(t{7});   % 已含小数点，如 '.456' → 0.456
end

if isempty(mon)
    error('utcg2datenum:UnknownMonth', '无法识别月份缩写："%s"', t{2});
end

dn = datenum(yr, mon, day, hr, mn, sec + frac);
end
