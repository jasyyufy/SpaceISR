function sats = gen_recon_const(params)
% GEN_RECON_CONST  生成侦察卫星星座轨道根数
%
% 构型：4轨道面 × 3颗 = 12颗
%       RAAN间隔45°，面内相位间隔120°，倾角55°，高度550km
%
% 输入：
%   params — SimParams()返回的参数结构体
%
% 输出：
%   sats   — 1×12 结构体数组，每元素含轨道根数字段：
%             .a(km) .e .i(rad) .RAAN(rad) .w(rad) .M0(rad) .epoch(JD)

arguments
    params (1,1) struct
end

mu  = params.mu;
R_E = params.R_E;
h   = params.orbit_height;
inc = deg2rad(params.inclination);
a   = R_E + h;                             % km，半长轴

N_pl  = params.N_planes;                   % 4
N_sv  = params.N_per_plane;                % 3
N_tot = N_pl * N_sv;                       % 12

% 初始化结构体数组
s0   = struct('a',a,'e',1e-3,'i',inc,'RAAN',0,'w',0,'M0',0,'epoch',params.t0);
sats = repmat(s0, N_tot, 1);

dRAAN = deg2rad(params.RAAN_spacing);      % 45° 间隔
dM    = 2*pi / N_sv;                       % 120° 面内相位间隔

idx = 1;
for pl = 0:N_pl-1
    RAAN = pl * dRAAN;
    for sv = 0:N_sv-1
        M0 = sv * dM;
        sats(idx).RAAN  = RAAN;
        sats(idx).M0    = M0;
        idx = idx + 1;
    end
end

end
