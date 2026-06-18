function [pos_ecef, vel_ecef] = propagate_j2(sats, t_vec)
% PROPAGATE_J2  带 J2 摄动的解析轨道传播（ECI → ECEF）
%
% 基于开普勒两体轨道叠加 J2 长期摄动项，输出各时刻 ECEF 位置和速度。
% GMST 采用 IAU 1982 标准公式（相对 J2000.0），保证多星坐标系统一。
%
% 输入：
%   sats  — (N_sat×1) struct 数组，每元素含字段：
%             a(km), e, i(rad), RAAN(rad), w(rad), M0(rad), epoch(JD)
%   t_vec — (1×N_t) double，时间向量（儒略日 JD）
% 输出：
%   pos_ecef — (N_sat×N_t×3) double，ECEF 位置（km）
%   vel_ecef — (N_sat×N_t×3) double，ECEF 速度（km/s）

arguments
    sats  (:,1) struct
    t_vec (1,:) double {mustBeNonempty}
end

mu      = 398600.4418;   % km³/s²
R_E     = 6378.137;      % km
J2      = 1.08263e-3;
omega_E = 7.2921150e-5;  % rad/s

N_sat = numel(sats);
N_t   = numel(t_vec);

pos_ecef = zeros(N_sat, N_t, 3);
vel_ecef = zeros(N_sat, N_t, 3);

for s = 1:N_sat
    a     = sats(s).a;
    e     = sats(s).e;
    inc   = sats(s).i;
    RAAN0 = sats(s).RAAN;
    w0    = sats(s).w;
    M0    = sats(s).M0;
    t0    = sats(s).epoch;   % JD

    n = sqrt(mu / a^3);      % rad/s

    % J2 长期漂移率（rad/s）
    p        = a * (1 - e^2);
    n_J2_fac = (3/2) * n * J2 * (R_E/p)^2;
    dRAAN_dt = -n_J2_fac * cos(inc);
    dw_dt    =  n_J2_fac * (5*cos(inc)^2 - 1) / 2;

    for k = 1:N_t
        dt = (t_vec(k) - t0) * 86400;   % 秒

        % 更新轨道根数（J2 长期项）
        M    = mod(M0 + n * dt, 2*pi);
        RAAN = RAAN0 + dRAAN_dt * dt;
        w    = w0    + dw_dt    * dt;

        % 解开普勒方程
        E  = kepler_solve(M, e);
        nu = 2 * atan2(sqrt(1+e)*sin(E/2), sqrt(1-e)*cos(E/2));

        % PQW 坐标系内位置与速度
        r_mag  = a * (1 - e*cos(E));
        p_orb  = a * (1 - e^2);
        r_pqw  = [r_mag*cos(nu); r_mag*sin(nu); 0];
        sp     = sqrt(mu / p_orb);
        v_pqw  = [-sp*sin(nu); sp*(e+cos(nu)); 0];

        % PQW → ECI
        R_mat  = rot_pqw2eci(RAAN, inc, w);
        r_eci  = R_mat * r_pqw;
        v_eci  = R_mat * v_pqw;

        % ECI → ECEF（IAU 1982 GMST，相对 J2000.0）
        T_UT1 = (t_vec(k) - 2451545.0) / 36525.0;
        theta_GMST_sec = 67310.54841 ...
                       + (876600*3600 + 8640184.812866) * T_UT1 ...
                       + 0.093104 * T_UT1^2 ...
                       - 6.2e-6   * T_UT1^3;
        theta_GMST = deg2rad(mod(theta_GMST_sec / 240, 360));

        cG = cos(theta_GMST);  sG = sin(theta_GMST);
        Rz = [ cG,  sG, 0;
              -sG,  cG, 0;
               0,   0,  1];

        r_ecef_k   = Rz * r_eci;
        v_eci_rot  = Rz * v_eci;
        v_ecef_k   = v_eci_rot - cross([0;0;omega_E], r_ecef_k);

        pos_ecef(s,k,:) = r_ecef_k;
        vel_ecef(s,k,:) = v_ecef_k;
    end
end
end
