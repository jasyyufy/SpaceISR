function sim_matlab_scale_compare_plot(R, opt)
% SIM_MATLAB_SCALE_COMPARE_PLOT  绘制多规模 MATLAB 内置仿真结果对比图
%
% 输入：
%   R   — (1×M) struct 数组，每元素含字段：N, p3, area, cep, rev_h
%   opt — sim_matlab inputParser 解析结果 struct

arguments
    R   (1,:) struct
    opt (1,1) struct
end

N_vals = [R.N];
figure('Name', '编队星座规模对比', 'Position', [50,50,1400,500]);

subplot(1,4,1);
bar(N_vals, [R.p3],    'FaceColor', [0.3 0.6 0.9]);
xlabel('簇数');  ylabel('%');  title('三星共视概率');  grid on;
xticks(N_vals);

subplot(1,4,2);
bar(N_vals, [R.rev_h], 'FaceColor', [0.9 0.5 0.2]);
xlabel('簇数');  ylabel('小时');  title('P1平均重访间隔');  grid on;
xticks(N_vals);

subplot(1,4,3);
bar(N_vals, [R.area]/1e7, 'FaceColor', [0.4 0.75 0.4]);
xlabel('簇数');  ylabel('×10⁷ km²');  title('时均可监视面积');  grid on;
xticks(N_vals);

subplot(1,4,4);
cep_meds = arrayfun(@(r) r.cep.median_m, R);
bar(N_vals, cep_meds, 'FaceColor', [0.7 0.3 0.7]);
xlabel('簇数');  ylabel('m');  title('TDOA定位CEP_{50}中位值');  grid on;
xticks(N_vals);

sgtitle(sprintf('三星编队星座规模对比（沿迹基线%.0fkm，法向基线%.0fkm）', ...
                opt.baseline_along, opt.baseline_cross), 'FontWeight', 'bold');
saveas(gcf, fullfile(opt.output_dir, 'fig_compare_all.png'));
end
