function R = rot_pqw2eci(RAAN, inc, w)
% ROT_PQW2ECI  轨道坐标系（PQW）到地心惯性坐标系（ECI）的旋转矩阵
%
% R = R3(-RAAN) · R1(-inc) · R3(-w)
%
% 输入（均为弧度）：
%   RAAN — 升交点赤经
%   inc  — 轨道倾角
%   w    — 近地点辐角
% 输出：
%   R    — 3×3 旋转矩阵

arguments
    RAAN (1,1) double
    inc  (1,1) double
    w    (1,1) double
end

cR = cos(RAAN);  sR = sin(RAAN);
ci = cos(inc);   si = sin(inc);
cw = cos(w);     sw = sin(w);

R = [ cR*cw - sR*sw*ci,  -cR*sw - sR*cw*ci,  sR*si;
      sR*cw + cR*sw*ci,  -sR*sw + cR*cw*ci, -cR*si;
      sw*si,               cw*si,              ci  ];
end
