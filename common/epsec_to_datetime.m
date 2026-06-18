function dt_str = epsec_to_datetime(ep_sec, t_origin)
% EPSEC_TO_DATETIME  将仿真历元秒偏移量转换为 yyyy-MM-dd HH:mm:ss 字符串
%
% 不依赖系统 locale，不解析月份字符串。
%
% 输入：
%   ep_sec   (:,1) double   — 相对仿真起始历元的秒偏移量（EpSec）
%   t_origin (1,1) datetime — 仿真起始历元（datetime 对象）
%                             或 (1,1) double（JD 儒略日）
% 输出：
%   dt_str   (:,1) cell     — 对应的时间字符串，格式 'yyyy-MM-dd HH:mm:ss'

arguments
    ep_sec   (:,1) double
    t_origin         % datetime 或 double（JD）
end

% 统一转为 datetime
if isnumeric(t_origin)
    t0 = datetime(t_origin, 'convertFrom', 'juliandate');
elseif isa(t_origin, 'datetime')
    t0 = t_origin;
else
    error('epsec_to_datetime:badInput', ...
        't_origin 必须是 datetime 对象或 JD 数值');
end

% 批量计算并格式化，不依赖 locale
dt_str = cell(numel(ep_sec), 1);
for k = 1:numel(ep_sec)
    t_abs = t0 + seconds(ep_sec(k));
    v = datevec(t_abs);
    dt_str{k} = sprintf('%04d-%02d-%02d %02d:%02d:%02d', ...
                         v(1), v(2), v(3), v(4), v(5), round(v(6)));
end
end
