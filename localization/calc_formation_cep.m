function cep_stats = calc_formation_cep(sat_pos, sat_vel, sats, cl_vis, cfg, t_vec)
% CALC_FORMATION_CEP  三星编队定位精度估算（TDOA/FDOA + 单星多普勒 CRLB）
%
% 算法说明：
%   TDOA/FDOA 定位：对每个时刻选取基线最长双星对，
%     基于 Fisher 信息矩阵计算 CRLB → CEP50
%   单星多普勒定位：对每颗星的过境弧段，在滑动窗口内
%     积累多普勒 Fisher 信息 → CEP50（精度较低，作参考）
%
% 输入：
%   sat_pos (N_sat,N_t,3) double  — ECEF 位置（km）
%   sat_vel (N_sat,N_t,3) double  — ECEF 速度（km/s）
%   sats    (N_sat,1)     struct  — 卫星信息（含 cluster_id, role）
%   cl_vis  (N_cl,N_t)   logical — 各簇可见性
%   cfg     (1,1) SimConfig       — 仿真配置
%   t_vec   (1,N_t)      double  — 时间向量（JD）
%
% 输出：
%   cep_stats (1,1) struct，字段：
%     .cep50_m     (1,N_t) double — TDOA/FDOA CEP50（m），不可定位时 NaN
%     .cep_dop     (N_rc,N_t) double — 单星多普勒 CEP50（m）
%     .frac_200m   (1,1) double — CEP50 < 200m 的时刻比例（%）
%     .frac_500m   (1,1) double — CEP50 < 500m 的时刻比例（%）
%     .median_m    (1,1) double — CEP50 中位值（m）

arguments (Input)
    sat_pos (:,:,:) double
    sat_vel (:,:,:) double
    sats    (:,1)   struct
    cl_vis  (:,:)   logical
    cfg     (1,1)   SimConfig
    t_vec   (1,:)   double {mustBeNonempty}
end

arguments (Output)
    cep_stats (1,1) struct
end

consts  = Constants();
C_LIGHT = consts.C_LIGHT;
SIGMA_T = consts.SIGMA_T;
SIGMA_F = consts.SIGMA_F;

N_t    = numel(t_vec);
dt     = cfg.timespan.time_step;   % 秒

%% ── 参数提取 ─────────────────────────────────────────────────────────────
sigma_t = SIGMA_T;                           % TDOA 精度（s）
sigma_f = SIGMA_F;                           % FDOA 精度（Hz）
c       = C_LIGHT;                           % 光速（m/s）
f0      = consts.F0_KU;                      % 载波频率（Hz）

T_ecef  = lla2ecef_custom(cfg.coverage.center_lat, cfg.coverage.center_lon, 0) * 1e3;  % m

% ENU 基向量（目标点处）
lat_r  = deg2rad(cfg.coverage.center_lat);
lon_r  = deg2rad(cfg.coverage.center_lon);
E_hat  = [-sin(lon_r);          cos(lon_r);       0       ];
N_hat  = [-sin(lat_r)*cos(lon_r); -sin(lat_r)*sin(lon_r); cos(lat_r)];

%% ── 只使用各簇 leader 星 ─────────────────────────────────────────────────
cl_ids     = unique([sats.cluster_id]);
N_cl       = numel(cl_ids);
leader_idx = zeros(N_cl, 1);
for ci = 1:N_cl
    idx   = find([sats.cluster_id] == cl_ids(ci));
    roles = {sats(idx).role};
    ldr   = idx(strcmp(roles, 'leader'));
    leader_idx(ci) = ldr(1);
end

% 取出 leader 星的位置和速度
rc_pos = sat_pos(leader_idx, :, :);   % [N_cl × N_t × 3]（km）
rc_vel = sat_vel(leader_idx, :, :);

% 可见性：取 cl_vis 中对应行（cl_vis 已是簇级可见性）
rc_vis = cl_vis;                       % [N_cl × N_t]

%% ── TDOA/FDOA 联合定位 CEP50 ─────────────────────────────────────────────
cep50 = calc_tdoa_fdoa_cep(rc_pos, rc_vel, rc_vis, ...
    T_ecef, E_hat, N_hat, c, f0, sigma_t, sigma_f, N_t);

%% ── 单星多普勒定位 CEP50 ─────────────────────────────────────────────────
cep_dop = calc_doppler_cep(rc_pos, rc_vel, rc_vis, ...
    T_ecef, E_hat, N_hat, c, f0, sigma_f, N_t, dt);

%% ── 统计指标 ─────────────────────────────────────────────────────────────
valid = cep50(~isnan(cep50));
if isempty(valid)
    med = NaN; f200 = 0; f500 = 0;
else
    med  = median(valid);
    f200 = mean(valid < 200) * 100;
    f500 = mean(valid < 500) * 100;
end

fprintf('  TDOA/FDOA CEP50 中位值：%.0fm，<200m：%.0f%%，<500m：%.0f%%\n', ...
        med, f200, f500);

cep_stats.cep50_m   = cep50;
cep_stats.cep_dop   = cep_dop;
cep_stats.median_m  = med;
cep_stats.frac_200m = f200;
cep_stats.frac_500m = f500;
end


%% ── TDOA/FDOA 内部函数 ───────────────────────────────────────────────────

function cep_mat = calc_tdoa_fdoa_cep(rc_pos, rc_vel, rc_vis, ...
        T_ecef, E_hat, N_hat, c, f0, sigma_t, sigma_f, N_t)
% 双星 TDOA/FDOA 联合定位，选基线最长双星对，CRLB → CEP50

arguments (Input)
    rc_pos  (:,:,:) double
    rc_vel  (:,:,:) double
    rc_vis  (:,:)   logical
    T_ecef  (3,1)   double
    E_hat   (3,1)   double
    N_hat   (3,1)   double
    c       (1,1)   double
    f0      (1,1)   double
    sigma_t (1,1)   double
    sigma_f (1,1)   double
    N_t     (1,1)   double
end

cep_mat = NaN(1, N_t);
C_obs   = diag([sigma_t^2, sigma_f^2]);

for k = 1:N_t
    rc_idx = find(rc_vis(:, k));
    if numel(rc_idx) < 2, continue; end

    % 选基线最长双星对
    best_pair = [rc_idx(1), rc_idx(2)];
    max_base  = 0;
    for a = 1:numel(rc_idx)
        for b = a+1:numel(rc_idx)
            r1 = squeeze(rc_pos(rc_idx(a), k, :)) * 1e3;
            r2 = squeeze(rc_pos(rc_idx(b), k, :)) * 1e3;
            bl = norm(r1 - r2);
            if bl > max_base
                max_base  = bl;
                best_pair = [rc_idx(a), rc_idx(b)];
            end
        end
    end

    r1 = squeeze(rc_pos(best_pair(1), k, :)) * 1e3;
    r2 = squeeze(rc_pos(best_pair(2), k, :)) * 1e3;
    v1 = squeeze(rc_vel(best_pair(1), k, :)) * 1e3;
    v2 = squeeze(rc_vel(best_pair(2), k, :)) * 1e3;

    rho1 = r1 - T_ecef;  d1 = norm(rho1);  u1 = rho1 / d1;
    rho2 = r2 - T_ecef;  d2 = norm(rho2);  u2 = rho2 / d2;
    if d1 < 1e3 || d2 < 1e3, continue; end

    % TDOA Jacobian
    dTDOA_dE = dot(u1 - u2, E_hat) / c;
    dTDOA_dN = dot(u1 - u2, N_hat) / c;

    % FDOA Jacobian（目标静止）
    grad1 = (v1 - dot(v1, u1) * u1) / d1;
    grad2 = (v2 - dot(v2, u2) * u2) / d2;
    dFDOA_vec = -f0 / c * (grad1 - grad2);
    dFDOA_dE  = dot(dFDOA_vec, E_hat);
    dFDOA_dN  = dot(dFDOA_vec, N_hat);

    J   = [dTDOA_dE, dTDOA_dN; dFDOA_dE, dFDOA_dN];
    FIM = J' * (C_obs \ J);
    if rcond(FIM) < 1e-12, continue; end

    CRLB  = inv(FIM);
    sig_E = sqrt(max(CRLB(1,1), 0));
    sig_N = sqrt(max(CRLB(2,2), 0));
    cep_mat(k) = 0.5887 * (sig_E + sig_N);
end
end


%% ── 单星多普勒内部函数 ───────────────────────────────────────────────────

function cep_dop = calc_doppler_cep(rc_pos, rc_vel, rc_vis, ...
        T_ecef, E_hat, N_hat, c, f0, sigma_f, N_t, dt)
% 单星多普勒定位，滑动窗口积累 Fisher 信息，CRLB → CEP50

arguments (Input)
    rc_pos  (:,:,:) double
    rc_vel  (:,:,:) double
    rc_vis  (:,:)   logical
    T_ecef  (3,1)   double
    E_hat   (3,1)   double
    N_hat   (3,1)   double
    c       (1,1)   double
    f0      (1,1)   double
    sigma_f (1,1)   double
    N_t     (1,1)   double
    dt      (1,1)   double
end

N_rc    = size(rc_pos, 1);
cep_dop = NaN(N_rc, N_t);

% 滑动窗口：前后各 win 个时刻（总 2*win+1 个多普勒测量）
win = max(2, round(30 / dt));   % 约 60 秒窗口，至少 2 步

for s = 1:N_rc
    for k = win+1 : N_t-win
        if ~rc_vis(s, k), continue; end

        FIM = zeros(2, 2);
        for kk = k-win : k+win
            if ~rc_vis(s, kk), continue; end

            r_S = squeeze(rc_pos(s, kk, :)) * 1e3;
            v_S = squeeze(rc_vel(s, kk, :)) * 1e3;

            rho = r_S - T_ecef;
            d   = norm(rho);
            if d < 1e3, continue; end
            u   = rho / d;

            % 多普勒对目标位置（E/N）的梯度
            grad    = f0 / c * (v_S - dot(v_S, u) * u) / d;
            dfd_dE  = dot(grad, E_hat);
            dfd_dN  = dot(grad, N_hat);

            g   = [dfd_dE; dfd_dN];
            FIM = FIM + (g * g') / sigma_f^2;
        end

        if rcond(FIM) < 1e-12, continue; end
        CRLB  = inv(FIM);
        sig_E = sqrt(max(CRLB(1,1), 0));
        sig_N = sqrt(max(CRLB(2,2), 0));
        cep_dop(s, k) = 0.5887 * (sig_E + sig_N);
    end
end
end
