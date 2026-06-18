function bl = estimate_baseline_raan(sat_i, sat_j, cfg)
% ESTIMATE_BASELINE_RAAN  估算两卫星平均轨道基线长度（km）
%
% 策略：
%   1. 从卫星名称直接解析簇号（C01/C02等）
%   2. 同簇：基线 = 编队构型基线（baseline_along 和 baseline_cross 的均方根）
%   3. 异簇：基线 = 2·r_orb·sin(|RAAN_i - RAAN_j|/2)，RAAN 差从簇号推算
%
% 注：直接读取 STK COM Propagator.InitialState.Representation.RAAN
%     在 STK 12.6 中属性路径不可靠，改用簇号解析。

arguments
    sat_i (1,1)
    sat_j (1,1)
    cfg   (1,1) SimConfig
end

R_E   = 6378.137;
r_orb = R_E + cfg.constellation.orbit_height;

% 从卫星名称解析簇号（格式 C01_Ldr / C02_FFore 等）
nm_i  = char(sat_i.InstanceName);
nm_j  = char(sat_j.InstanceName);
tok_i = regexp(nm_i, '(?<=C)\d+', 'match', 'once');
tok_j = regexp(nm_j, '(?<=C)\d+', 'match', 'once');

if isempty(tok_i) || isempty(tok_j)
    % 解析失败，返回默认值
    bl = max(cfg.constellation.baseline_along, cfg.constellation.baseline_cross);
    return;
end

cl_i = str2double(tok_i);
cl_j = str2double(tok_j);

if cl_i == cl_j
    % 簇内：编队构型基线
    bl = sqrt(cfg.constellation.baseline_along^2 + cfg.constellation.baseline_cross^2) / sqrt(2);
    bl = max(bl, max(cfg.constellation.baseline_along, cfg.constellation.baseline_cross));
else
    % 簇间：根据 RAAN 间距估算
    % 各簇 RAAN 均匀分布：RAAN_k = (k-1) * RAAN_spacing（度）
    raan_i   = (cl_i - 1) * cfg.constellation.RAAN_spacing;
    raan_j   = (cl_j - 1) * cfg.constellation.RAAN_spacing;
    d_raan   = abs(raan_i - raan_j);
    if d_raan > 180, d_raan = 360 - d_raan; end
    bl = 2 * r_orb * sind(d_raan / 2);
end

bl = max(bl, 1.0);  % 最小 1 km，避免返回 0
end
