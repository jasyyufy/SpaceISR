function cp_name = get_windows_codepage()
% GET_WINDOWS_CODEPAGE  获取 Windows 系统 ANSI 代码页名称
%
% 用于 stk_connect 在连接 STK COM 前设置 MATLAB 字符集，避免中文乱码。
% 通过 .NET API 获取系统代码页编号，映射为 MATLAB 接受的字符集名称。
%
% 输出：
%   cp_name — char，如 'GBK'、'Big5'、'Shift_JIS' 等

arguments
end

cp_id = get_ansi_codepage_id();

cp_map = containers.Map( ...
    {936, 950, 932, 949, 1252, 1250, 1251, 1253, 1254, 20936, 54936}, ...
    {'GBK','Big5','Shift_JIS','EUC-KR','windows-1252', ...
     'windows-1250','windows-1251','windows-1253','windows-1254', ...
     'GB2312','GB18030'});

if isKey(cp_map, cp_id)
    cp_name = cp_map(cp_id);
else
    cp_name = sprintf('windows-%d', cp_id);
end
end
