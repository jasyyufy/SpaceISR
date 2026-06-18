function r_ecef = lla2ecef_custom(lat_deg, lon_deg, h_km)
% LLA2ECEF_CUSTOM  大地坐标（经纬高）转 ECEF 坐标（WGS84，不依赖 Aerospace Toolbox）
%
% 输入：
%   lat_deg — 纬度（度），标量，[-90, 90]
%   lon_deg — 经度（度），标量，[-180, 180]
%   h_km    — 海拔高度（km），标量，默认 0
% 输出：
%   r_ecef  — ECEF 坐标 [x;y;z]（km）

arguments
    lat_deg (1,1) double {mustBeInRange(lat_deg, -90, 90)}
    lon_deg (1,1) double {mustBeInRange(lon_deg, -180, 180)}
    h_km    (1,1) double = 0
end

% WGS84 参数
a  = 6378.137;           % km，赤道半径
f  = 1 / 298.257223563;  % 扁率
e2 = 2*f - f^2;          % 第一偏心率平方

lat = deg2rad(lat_deg);
lon = deg2rad(lon_deg);

N = a / sqrt(1 - e2 * sin(lat)^2);   % 卯酉圈曲率半径

r_ecef = [ (N + h_km) * cos(lat) * cos(lon);
           (N + h_km) * cos(lat) * sin(lon);
           (N*(1 - e2) + h_km) * sin(lat) ];
end
