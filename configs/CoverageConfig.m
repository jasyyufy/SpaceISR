classdef CoverageConfig
% COVERAGECONFIG  覆盖区域与网格分析参数
%
% 支持两种分析模式（由 global_coverage 切换）：
%
%  【区域分析】global_coverage = false（默认）
%    对以 (center_lat, center_lon) 为中心、半径 radius 的圆形区域生成均匀网格，
%    grid_step 参考：
%      2.0° → ~61  格点，约 2 min（快速预览）
%      1.0° → ~229 格点，约 8 min（推荐）
%
%  【全球分析】global_coverage = true
%    纬度均匀按 lat_res 划分；经度步长随纬度升高而增大（等面积采样），
%    格点总数约 global_lat_step² × π 量级，与均匀网格相比节省约 30% 计算量。
%    global_lat_step 参考：
%      5°  → ~1368 格点，约 45 min（快速全球）
%      3°  → ~3828 格点，约 2 h （推荐）
%      2°  → ~8648 格点，约 4 h （精细全球）

    properties
        % ── 通用 ──────────────────────────────────────────────────────

        % 卫星最低仰角约束（度），低于此仰角视为不可见，典型值 5–10°
        elev_min (1,1) double {mustBeNonnegative, mustBeLessThan(elev_min, 90)} = 5

        % 分析模式选择
        %   false（默认）— 区域分析
        %   true          — 全球分析
        global_coverage (1,1) logical = false

        % ── 区域分析参数（global_coverage = false 时使用）──────────────

        % 分析区域中心纬度（度，北纬为正）
        center_lat (1,1) double {mustBeGreaterThanOrEqual(center_lat, -90), ...
                            mustBeLessThanOrEqual(center_lat, 90)} = 35

        % 分析区域中心经度（度，东经为正）
        center_lon (1,1) double {mustBeGreaterThanOrEqual(center_lon, -180), ...
                            mustBeLessThanOrEqual(center_lon, 180)} = 115

        % 分析区域半径（度），1° ≈ 111 km；默认 8° ≈ 888 km
        radius (1,1) double {mustBePositive, mustBeLessThan(radius, 90)} = 8

        % 区域分析网格分辨率（度），建议范围 1.0–2.0
        grid_step (1,1) double {mustBePositive, mustBeLessThanOrEqual(grid_step, 5)} = 1.0

        % ── 全球分析参数（global_coverage = true 时使用）───────────────

        % 全球分析纬度分辨率（度）
        % 经度步长由各纬度带的球面等面积条件自动推算，无需单独配置
        % 推荐值：
        %   10° → ~404  格点，几分钟（快速预览）
        %    5° → ~1632 格点，约 45 min（推荐，正式分析）
        %    3° → ~4536 格点，约  2 h （精细，通常无必要）
        % 注：步长应小于单星覆盖半径（600km轨道约19°），10° 以内均可接受
        global_lat_step (1,1) double {mustBePositive, mustBeLessThanOrEqual(global_lat_step, 90)} = 5

        % 全球分析的纬度覆盖范围（度）
        % 极区覆盖意义有限且格点密度低，默认限制到 ±85°
        global_lat_limit (1,1) double {mustBePositive, mustBeLessThanOrEqual(global_lat_limit, 90)} = 85
    end
end
