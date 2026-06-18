classdef SimConfig
% SIMCONFIG  三星编队星座仿真统一配置类
%
% 将所有仿真参数按功能分组，每个分组是独立的配置子类。
% 实例化后通过属性点访问，IDE 支持自动补全。
%
% 子类文件（均位于 common/ 目录）：
%   ConstellationConfig — 星座构型与编队基线
%   CoverageConfig      — 覆盖区域与网格精度
%   TimespanConfig      — 仿真时段
%   OutputConfig        — 输出目录与批量模式
%   StkConfig           — STK 专用参数
%
% 典型用法（在 config.m 中实例化后传入 main.m）：
%   cfg = SimConfig();
%   cfg.mode = 'stk';
%   cfg.constellation.N_clusters = 8;
%   main

    properties
        % 仿真模式
        %   'matlab' — 纯 MATLAB 模式（J2 解析传播，快速估算，跨平台）
        %   'stk'    — STK 联合仿真模式（精确数值传播，需 STK 12.6 + Windows）
        mode (1,1) string {mustBeMember(mode, ["matlab","stk","matlab_scale_compare","matlab_stk_compare"])} = "matlab"

        % 星座构型与编队基线参数
        constellation (1,1) ConstellationConfig = ConstellationConfig()

        % 覆盖区域与网格分析参数
        coverage (1,1) CoverageConfig = CoverageConfig()

        % 仿真时段参数
        timespan (1,1) TimespanConfig = TimespanConfig()

        % 输出控制参数
        output (1,1) OutputConfig = OutputConfig()

        % STK 专用参数（mode='matlab' 时忽略）
        stk (1,1) StkConfig = StkConfig()

        % 功能开关（启用/禁用各仿真模块）
        features (1,1) FeaturesConfig = FeaturesConfig()

        % 链路预算参数（features.link_analysis=true 时生效）
        link (1,1) LinkConfig = LinkConfig()
    end

    methods

        function obj = SimConfig()
        % SIMCONFIG  构造函数，使用各子类默认值初始化
        end

        function disp(obj)
        % DISP  控制台打印配置摘要
            fprintf('\n┌─────────────────────────────────────────────┐\n');
            fprintf('│            SimConfig 仿真配置摘要             │\n');
            fprintf('├─────────────────────────────────────────────┤\n');
            fprintf('│ 仿真模式   : %-30s │\n', upper(obj.mode));
            fprintf('│ 星座规模   : %d 簇 %d 颗%-24s│\n', ...
                obj.constellation.N_clusters, obj.constellation.N_sat, '');
            fprintf('│ 轨道       : %.0f km  倾角 %.0f°%-18s│\n', ...
                obj.constellation.orbit_height, obj.constellation.inclination, '');
            fprintf('│ 编队基线   : 沿迹 %.0f km  法向 %.0f km (等效 %.0f km)%s│\n', ...
                obj.constellation.baseline_along, obj.constellation.baseline_cross, ...
                obj.constellation.B_eff_km, '');
            fprintf('│ 天线       : %s  半波束角 %.0f°%s│\n', ...
                obj.constellation.antenna.beam_type, ...
                obj.constellation.antenna.half_angle, '');
            if obj.coverage.global_coverage
                fprintf('│ 分析区域   : 全球  纬度步长 %.0f°  纬度范围 ±%.0f°%-12s│\n', ...
                    obj.coverage.global_lat_step, obj.coverage.global_lat_limit, '');
            else
                fprintf('│ 分析区域   : (%.0f°N, %.0f°E)  半径 %.0f°  网格 %.1f°%-3s│\n', ...
                    obj.coverage.center_lat, obj.coverage.center_lon, ...
                    obj.coverage.radius, obj.coverage.grid_step, '');
            end
            fprintf('│ 仿真时段   : %s%-15s│\n', obj.timespan.t_start, '');
            fprintf('│              %s%-15s│\n', obj.timespan.t_stop, '');
            fprintf('│ 输出目录   : %-30s │\n', obj.output.output_dir);
            if obj.mode == "stk"
                fprintf('│ STK 场景   : %-30s │\n', obj.stk.scenario_name);
                fprintf('│ 关闭 STK   : %-30s │\n', string(obj.stk.cleanup));
            end
            fprintf('└─────────────────────────────────────────────┘\n\n');
        end

        function validate(obj)
        % VALIDATE  跨字段一致性检查（属性验证器只能检查单字段约束）
        %
        % 检查项：
        %   1. RAAN_spacing 与 N_clusters 的几何一致性
        %   2. STK 模式仅支持 Windows 平台

            % RAAN_spacing 与 N_clusters 的推荐关系（1 簇时无意义，跳过）
            if obj.constellation.N_clusters > 1
                expected = 360 / obj.constellation.N_clusters;
                if abs(obj.constellation.RAAN_spacing - expected) > 0.5
                    warning('SimConfig:raan', ...
                        'RAAN_spacing=%.0f° 与 N_clusters=%d 不匹配（推荐 %.0f°）', ...
                        obj.constellation.RAAN_spacing, ...
                        obj.constellation.N_clusters, expected);
                end
            end

            % STK 模式平台限制
            if obj.mode == "stk" && ~ispc()
                error('SimConfig:platform', ...
                    'STK 模式仅支持 Windows（STK COM 接口限制）\n请改用 MATLAB 模式。');
            end

            fprintf('[SimConfig] 配置校验通过\n');
        end

    end
end
