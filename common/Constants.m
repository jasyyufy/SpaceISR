function consts = Constants()
% CONSTANTS  物理常数单例（persistent 缓存，无需全局变量或传参）
%
% 用法：在需要常量的地方直接调用：
%   consts = Constants();
%   rho = acos(consts.R_E * cos(el) / (consts.R_E + h)) - el;
%
% 原理：persistent 变量在同一 MATLAB 会话内只初始化一次，
% 后续调用直接返回缓存值，开销极小（相当于一次函数调用 + 指针返回）。
% 无需 global 声明，无需传参，不污染工作区。

persistent C

if isempty(C)
    %% 地球几何与引力
    C.R_E     = 6378.137;           % 地球赤道半径（km）
    C.MU      = 398600.4418;        % 地心引力常数（km³/s²）
    C.J2      = 1.08263e-3;         % 地球引力场 J2 项
    C.OMEGA_E = 7.2921150e-5;       % 地球自转角速度（rad/s）
    C.F_EARTH = 1 / 298.257223563;  % 地球扁率（WGS84）

    %% 电磁波
    C.C_LIGHT  = 2.99792458e8;      % 光速（m/s）
    C.F0_KU    = 14.25e9;           % 星链 Ku 上行载波频率（Hz）
    C.LAMBDA_KU = C.C_LIGHT / C.F0_KU;  % 波长（m）

    %% 星链 Ku 上行信号参数（TDOA 信噪比估算用）
    C.EIRP_T   = 41;                % 终端 EIRP（dBW）
    C.G_T_PEAK = 38;                % 天线峰值增益（dBi）
    C.HPBW_T   = 2.5;               % 半功率波束宽度（°）
    C.B_SIG    = 250e6;             % 信号带宽（Hz）

    %% 侦察接收机参数
    C.G_R    = 23;                  % 接收天线增益（dBi）
    C.T_SYS  = 300;                 % 系统噪声温度（K）
    C.NF     = 2.5;                 % 噪声系数（dB）
    C.B_DET  = 4e6;                 % 检测带宽（Hz）
    C.T_INT  = 1.0;                 % 积分时间（s）
    C.SNR_TH = 3.0;                 % 检测门限 SNR（dB）

    %% TDOA 定位误差参数
    C.SIGMA_T   = 5e-9;             % 簇内时钟同步误差（s）
    C.SIGMA_F   = 0.1;              % 频率测量误差（Hz）
    C.DELTA_R_S = 10;               % 卫星位置误差（m）
    C.DELTA_V_S = 0.01;             % 卫星速度误差（m/s）
end

consts = C;
end
