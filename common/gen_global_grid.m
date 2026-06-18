function [gp_lats, gp_lons] = gen_global_grid(lat_res, lat_max)
% GEN_GLOBAL_GRID  生成全球等面积格点坐标
%
% 纬度按 lat_res 均匀划分；每个纬度带的经度步长根据球面等面积条件
% 自动推算（lon_res = lat_res / cos(lat)），从而保证各格点代表的
% 球面面积近似相等，避免高纬度区域过度采样。
%
% 极区（|lat| > lat_max）通常覆盖意义有限，默认不纳入。
%
% 输入：
%   lat_res (1,1) double — 纬度分辨率（度），同时作为赤道处的经度步长基准
%   lat_max (1,1) double — 纬度覆盖上限（度），超出部分不生成格点
%
% 输出：
%   gp_lats (1,N) double — 格点纬度数组
%   gp_lons (1,N) double — 格点经度数组
%
% 格点数估算：
%   N ≈ (2·lat_max / lat_res) × (360 / lat_res) / π × π ≈ 720·lat_max / lat_res²
%   lat_res=5°, lat_max=85° → ~1368 格点
%   lat_res=3°, lat_max=85° → ~3828 格点
%   lat_res=2°, lat_max=85° → ~8648 格点

arguments
    lat_res (1,1) double {mustBePositive, mustBeLessThanOrEqual(lat_res, 90)}
    lat_max (1,1) double {mustBePositive, mustBeLessThanOrEqual(lat_max, 90)}
end

gp_lats = zeros(1, 0);
gp_lons = zeros(1, 0);

lats = -lat_max : lat_res : lat_max;

for lat = lats
    % 等面积经度步长：赤道步长 / cos(lat)
    % 在极点附近（|lat| > 89°）钳制为 360°（仅一个格点）
    cos_lat = cosd(lat);
    if cos_lat < cosd(89)
        lon_res_i = 360;
    else
        lon_res_i = lat_res / cos_lat;
        lon_res_i = min(lon_res_i, 360);
    end

    % 经度格点从 -180° 到 180°，首尾不重复
    lons = -180 : lon_res_i : 180 - lon_res_i * 0.5;

    n = numel(lons);
    gp_lats = [gp_lats, repmat(lat, 1, n)]; %#ok<AGROW>
    gp_lons = [gp_lons, lons];              %#ok<AGROW>
end

% 去除重复格点（经度步长取整时可能产生）
coords  = unique([gp_lats; gp_lons]', 'rows');
gp_lats = coords(:, 1)';
gp_lons = coords(:, 2)';
end
