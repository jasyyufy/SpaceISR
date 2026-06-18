classdef ConstellationConfig
% CONSTELLATIONCONFIG  星座构型与三星编队基线参数
%
% 控制卫星数量、轨道面分布和三星编队几何构型。
% RAAN_spacing 建议与 N_clusters 保持 360/N_clusters 的几何关系：
%   1 簇 → 360°，2 簇 → 180°，4 簇 → 90°，8 簇 → 45°

    properties
        % 编队簇数（每簇 3 颗星，总星数 = N_clusters × 3）
        % 可选值：1 / 2 / 4 / 8
        N_clusters (1,1) double {mustBeMember(N_clusters, [1,2,4,8])} = 4

        % 卫星天线配置（所有卫星使用相同天线）
        antenna    (1,1) AntennaConfig = AntennaConfig()

        % 轨道高度（km）
        % 典型范围：400–1200 km；当前设计值 550 km
        orbit_height (1,1) double {mustBePositive, mustBeLessThan(orbit_height, 2000)} = 550

        % 轨道倾角（度）
        % 55° 可较好覆盖中低纬度目标区
        inclination (1,1) double {mustBeNonnegative, mustBeLessThanOrEqual(inclination, 180)} = 55

        % 相邻簇升交点赤经（RAAN）间隔（度）
        % 建议保持 360 / N_clusters 的关系
        RAAN_spacing (1,1) double {mustBePositive, mustBeLessThanOrEqual(RAAN_spacing, 360)} = 90

        % 编队沿迹基线（km）：沿轨道飞行方向的星间距
        % 是 TDOA 定位的主要基线，越长定位精度越高
        baseline_along (1,1) double {mustBePositive} = 150

        % 编队法向基线（km）：垂直轨道面方向的星间距
        % 辅助 TDOA 测量，提高横向定位精度
        baseline_cross (1,1) double {mustBePositive} = 80
    end

    properties (Dependent)
        % 等效基线（km）— 只读，由 baseline_along 和 baseline_cross 自动计算
        % 公式：sqrt((L_T/2)^2 + L_N^2)，决定 CEP50 精度
        B_eff_km

        % 卫星总数 — 只读，自动计算
        N_sat
    end

    methods
        function val = get.B_eff_km(obj)
            val = sqrt((obj.baseline_along / 2)^2 + obj.baseline_cross^2);
        end

        function val = get.N_sat(obj)
            val = obj.N_clusters * 3;
        end
    end
end
