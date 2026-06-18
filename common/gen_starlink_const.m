function sats = gen_starlink_const(params)
% GEN_STARLINK_CONST  生成星链卫星仿真子集轨道根数
%
% 基于params.sl_shells中定义的Shell参数，
% 对每个Shell选取params.sl_subset_per_shell个轨道面，
% 均匀分布RAAN，生成仿真用的星链卫星子集。
%
% 输入：
%   params — SimParams()返回的参数结构体
%
% 输出：
%   sats   — N×1 结构体数组，字段同gen_recon_const

arguments
    params (1,1) struct
end

R_E    = params.R_E;
shells = params.sl_shells;       % [h, inc, N_plane, N_per_plane, el_min]
n_sub  = params.sl_subset_per_shell;  % 每Shell取几个轨道面

sats = struct('a',{},'e',{},'i',{},'RAAN',{},'w',{},'M0',{},'epoch',{});

for sh = 1:size(shells,1)
    h_sh   = shells(sh,1);          % km
    inc_sh = deg2rad(shells(sh,2)); % rad
    N_pl   = shells(sh,3);          % 总轨道面数
    N_sv   = shells(sh,4);          % 每面卫星数

    a_sh   = R_E + h_sh;

    % 选取子集：均匀间隔的n_sub个轨道面
    pl_idx = round(linspace(0, N_pl-1, min(n_sub, N_pl)));
    pl_idx = unique(pl_idx);

    for pl = pl_idx
        RAAN = pl * (2*pi / N_pl);
        for sv = 0:N_sv-1
            M0 = sv * (2*pi / N_sv);
            s.a     = a_sh;
            s.e     = 1e-4;
            s.i     = inc_sh;
            s.RAAN  = RAAN;
            s.w     = 0;
            s.M0    = M0;
            s.epoch = params.t0;
            sats(end+1,1) = s; %#ok<AGROW>
        end
    end
end

end
