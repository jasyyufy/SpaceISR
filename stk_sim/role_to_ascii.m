function abbr = role_to_ascii(role)
% ROLE_TO_ASCII  将 gen_formation_const 的 role 字符串转为简短 ASCII 缩写
%
% 用于生成 STK 卫星对象名称，确保名称不含中文或特殊字符。
%
% 输入：
%   role — (1×1) string，角色名称，如 'leader'/'follower_fore'/'follower_cross'
% 输出：
%   abbr — (1×1) string，ASCII 缩写

arguments
    role (1,1) string
end

switch role
    case "leader",          abbr = "Ldr";
    case "follower_fore",   abbr = "FFore";
    case "follower_cross",  abbr = "FCross";
    otherwise,              abbr = strrep(role, "_", "");
end
end
