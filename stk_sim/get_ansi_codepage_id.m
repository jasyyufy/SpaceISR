function cp_id = get_ansi_codepage_id()
% GET_ANSI_CODEPAGE_ID  通过 .NET 或 PowerShell 获取 Windows ANSI 代码页编号
%
% 输出：
%   cp_id — (1×1) double，代码页整数编号，如 936（GBK）

arguments
end

try
    % MATLAB 2025a 支持 .NET 调用（最可靠）
    cp_id = double( ...
        System.Globalization.CultureInfo.CurrentCulture.TextInfo.ANSICodePage);
catch
    try
        [~, cp_str] = system( ...
            'powershell -Command "[System.Text.Encoding]::Default.CodePage"');
        cp_id = str2double(strtrim(cp_str));
    catch
        cp_id = 936;   % 中文 Windows 默认 GBK
    end
end
end
