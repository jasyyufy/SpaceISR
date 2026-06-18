classdef AntennaConfig
% ANTENNACONFIG  卫星天线参数配置
%
% 支持两种波束类型：
%   conical — 圆锥波束（硬边界，θ <= θ_half 即覆盖）
%   horn    — 喇叭天线（高斯波束近似，θ_half 为3dB半波束宽度）
%
% 两种类型在几何覆盖仿真中均以 θ_half 作为覆盖边界；
% 区别在于 horn 类型同时记录增益分布，用于将来的信噪比计算扩展。
%
% 用法：
%   ant = AntennaConfig();
%   ant.beam_type   = "horn";
%   ant.half_angle  = 45;   % 度
%
% 示例参数含义：
%   half_angle=35°（默认）：对应地面仰角约51.5°，覆盖半径约394km，天线约束有效
%   half_angle=67°：接近地平线（η_max），约等效仰角0°，天线约束趋于失效
%   half_angle < 67°：天线约束比仰角门限更严格，实际覆盖由天线决定

    properties
        % 波束类型
        %   "conical" — 圆锥波束（硬边界截止）
        %   "horn"    — 喇叭天线（高斯波束，3dB截止）
        beam_type  (1,1) string {mustBeMember(beam_type, ["conical","horn"])} = "conical"

        % 天线半波束宽度（度）
        %   conical：几何半锥角（0°~90°）
        %   horn：   3dB 半波束宽度（0°~90°）
        % 35°：对应地面仰角约51.5°，覆盖半径约394km，天线约束有效
        half_angle (1,1) double {mustBePositive, mustBeLessThanOrEqual(half_angle,90)} = 35

        % 天线轴指向（保留，当前版本固定指向星下点方向）
        %   "nadir"   — 指向星下点（正下方）
        pointing   (1,1) string {mustBeMember(pointing, ["nadir"])} = "nadir"

        % 喇叭天线峰值增益（dBi），用于增益分布计算（horn 类型有效）
        peak_gain_dBi (1,1) double = 0
    end

    methods
        function obj = AntennaConfig()
        % 构造函数，使用属性默认值
        end

        function in_beam = check_beam(obj, theta_deg)
        % CHECK_BEAM  判断偏轴角 theta_deg（度）是否在波束覆盖范围内
        %
        % 输入：
        %   theta_deg (:,:) double — 相对天线轴的角度（度），可为矩阵
        % 输出：
        %   in_beam   (:,:) logical — true = 在波束内

        arguments (Input)
            obj       (1,1) AntennaConfig
            theta_deg (:,:) double {mustBeNonnegative}
        end

        arguments (Output)
            in_beam (:,:) logical
        end

        in_beam = theta_deg <= obj.half_angle;
        end

        function g_dB = gain_pattern(obj, theta_deg)
        % GAIN_PATTERN  计算偏轴角处的天线增益（dB）
        %
        % conical：波束内均为峰值增益，波束外为 -Inf
        % horn：   高斯波束近似 G(θ) = G0 - 2.77*(θ/θ_3dB)²
        %
        % 输入：
        %   theta_deg (:,:) double — 偏轴角（度）
        % 输出：
        %   g_dB      (:,:) double — 增益（dB）

        arguments (Input)
            obj       (1,1) AntennaConfig
            theta_deg (:,:) double {mustBeNonnegative}
        end

        arguments (Output)
            g_dB (:,:) double
        end

        switch obj.beam_type
            case "conical"
                g_dB = obj.peak_gain_dBi * ones(size(theta_deg));
                g_dB(theta_deg > obj.half_angle) = -Inf;

            case "horn"
                g_dB = obj.peak_gain_dBi - 2.77 * (theta_deg / obj.half_angle).^2;
        end
        end

        function disp(obj)
        % DISP  显示天线配置摘要
            fprintf('  天线类型  : %s\n', obj.beam_type);
            switch obj.beam_type
                case "conical"
                    fprintf('  半锥角    : %.1f°（硬边界截止）\n', obj.half_angle);
                case "horn"
                    fprintf('  3dB半波束 : %.1f°（高斯增益分布）\n', obj.half_angle);
                    fprintf('  峰值增益  : %.1f dBi\n', obj.peak_gain_dBi);
            end
            fprintf('  天线指向  : %s\n', obj.pointing);
        end
    end
end
