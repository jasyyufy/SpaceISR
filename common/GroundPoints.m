function gp = GroundPoints()
% GROUNDPOINTS  六个典型地面目标点（persistent 缓存单例）
%
% 用法：gp = GroundPoints();
%   gp.coords   (6×2) double  — [纬度, 经度]（度）
%   gp.ids      (1×6) cell    — STK InstanceName（纯 ASCII）
%   gp.names    (1×6) cell    — 中文描述名称

persistent GP

if isempty(GP)
    GP.coords = [
        35.0, 115.0;   % P1 中国中部（基准点）
        15.0, 115.0;   % P2 南海
        50.0, 130.0;   % P3 东北亚
        40.0,  65.0;   % P4 中亚
        25.0, 140.0;   % P5 西太平洋
        10.0,  75.0;   % P6 印度洋
    ];

    GP.ids = {'P1_35N115E', 'P2_15N115E', 'P3_50N130E', ...
              'P4_40N065E', 'P5_25N140E', 'P6_10N075E'};

    GP.names = {'P1 中国中部', 'P2 南海', 'P3 东北亚', ...
                'P4 中亚',     'P5 西太平洋', 'P6 印度洋'};
end

gp = GP;
end
