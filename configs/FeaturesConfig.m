classdef FeaturesConfig
% FEATURESCONFIG  功能开关配置
%
% 控制仿真中各功能模块的启用状态，关闭不需要的模块可显著缩短运行时间。
%
% 默认状态：覆盖分析开启，链路计算和定位仿真关闭。

    properties
        % 覆盖分析：计算地面点过境统计、区域/全球网格覆盖、输出覆盖图和 CSV
        % 关闭后跳过 [4/5] 步骤，适合只关注轨道传播结果的场景
        coverage_analysis (1,1) logical = true

        % 链路计算：计算侦察卫星对 P1 点的信号链路和可见概率（[2/5] 步骤）
        % 关闭后跳过可见性分析和面积计算（[2/5] 和 [3/5]）
        link_analysis     (1,1) logical = false

        % 定位仿真：计算 TDOA 三星定位 CEP50（[5/5] 步骤）
        %           和单簇三星覆盖面积详情（[4c/5] 步骤）
        % 关闭后跳过定位精度估算，适合只分析覆盖性能的场景
        localization      (1,1) logical = false
    end
end
