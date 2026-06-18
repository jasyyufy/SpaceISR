classdef LinkConfig
% LINKCONFIG  链路预算配置参数
%
% 对应 stk_sigint_sim 参考代码中的 scenario_config 发射/接收机部分。
% 用于 features.link_analysis = true 时的 STK 链路预算计算。

    properties
        % 发射机参数（目标地面信号源）
        frequency_ghz  (1,1) double = 0.3125   % 载波频率（GHz）
        eirp_dbw       (1,1) double = 19.0     % EIRP（dBW）
        data_rate_mbps (1,1) double = 0.01     % 数据率（Mb/s）

        % 接收机参数（侦察卫星）
        gt_db_k        (1,1) double = -3.4     % 品质因数 G/T（dB/K）
        bandwidth_mhz  (1,1) double = 1.0      % 接收带宽（MHz）

        % RF 环境损耗开关
        atmos_loss (1,1) logical = true    % 大气吸收
        rain_loss  (1,1) logical = false   % 雨衰（建议 3GHz 以上启用）
        iono_loss  (1,1) logical = true    % 电离层衰落
    end
end
