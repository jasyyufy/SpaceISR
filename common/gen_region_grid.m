function [gp_lats, gp_lons] = gen_region_grid(center_lat, center_lon, radius, grid_step)
% GEN_REGION_GRID  生成圆形区域内的均匀格点坐标
%
% 在以 (center_lat, center_lon) 为中心、半径 radius 的圆形区域内，
% 按 grid_step × grid_step 的等经纬度网格生成格点，中心点排在首位。
%
% 输入：
%   center_lat    (1,1) double — 区域中心纬度（度，北纬为正）
%   center_lon    (1,1) double — 区域中心经度（度，东经为正）
%   radius   (1,1) double — 区域半径（度）
%   grid_step (1,1) double — 网格分辨率（度）
%
% 输出：
%   gp_lats (1,N) double — 格点纬度数组
%   gp_lons (1,N) double — 格点经度数组

arguments
    center_lat    (1,1) double {mustBeGreaterThanOrEqual(center_lat,  -90), mustBeLessThanOrEqual(center_lat,  90)}
    center_lon    (1,1) double {mustBeGreaterThanOrEqual(center_lon, -180), mustBeLessThanOrEqual(center_lon, 180)}
    radius   (1,1) double {mustBePositive, mustBeLessThan(radius, 90)}
    grid_step (1,1) double {mustBePositive}
end

gp_lats = zeros(1, 0);
gp_lons = zeros(1, 0);

lat = center_lat - radius;
while lat <= center_lat + radius + 1e-9
    lon = center_lon - radius;
    while lon <= center_lon + radius + 1e-9
        % 球面距离判断（用余弦比较，对小区域等价于欧氏距离）
        d_lat = lat - center_lat;
        d_lon = (lon - center_lon) * cosd(center_lat);   % 经度差折算到纬度等效度数
        if sqrt(d_lat^2 + d_lon^2) <= radius
            gp_lats(end+1) = round(lat / grid_step) * grid_step; %#ok<AGROW>
            gp_lons(end+1) = round(lon / grid_step) * grid_step; %#ok<AGROW>
        end
        lon = lon + grid_step;
    end
    lat = lat + grid_step;
end

% 中心点排首位（后续统计以第一个格点为代表）
[~, ci] = min((gp_lats - center_lat).^2 + (gp_lons - center_lon).^2);
if ci > 1
    gp_lats = [gp_lats(ci), gp_lats([1:ci-1, ci+1:end])];
    gp_lons = [gp_lons(ci), gp_lons([1:ci-1, ci+1:end])];
end
end
