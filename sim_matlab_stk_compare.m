function sim_matlab_stk_compare(cfg)
% SIM_MATLAB_STK_COMPARE  依次运行 MATLAB 独立仿真和 STK 联合仿真，自动对比结果
%
% 流程：
%   1. MATLAB 仿真，结果保存至 <output_dir>/matlab/
%   2. STK 仿真，  结果保存至 <output_dir>/stk/
%   3. 读取两侧过境详情 CSV，生成 MATLAB vs STK 对比图与对比表
%      保存至 <output_dir>/matlab_stk_compare/
%
% 输入：
%   cfg (1,1) SimConfig — 仿真配置对象，mode 字段将被内部覆盖

arguments (Input)
    cfg (1,1) SimConfig
end

% 所有子目录均使用绝对路径，避免 STK 仿真 cd 到 stk_sim/ 后路径错位
root_dir = fileparts(mfilename('fullpath'));
base_dir = fullfile(root_dir, char(cfg.output.output_dir));
dir_mat  = fullfile(base_dir, 'matlab');
dir_stk  = fullfile(base_dir, 'stk');
dir_cmp  = fullfile(base_dir, 'matlab_stk_compare');
for d = {dir_mat, dir_stk, dir_cmp}
    if ~exist(d{1}, 'dir'), mkdir(d{1}); end
end

N_cl = cfg.constellation.N_clusters;

%% ── 步骤1：MATLAB 独立仿真 ───────────────────────────────────────────
fprintf('\n══════════════════════════════════════════\n');
fprintf(' [1/3] MATLAB 独立仿真（%d簇）\n', N_cl);
fprintf('══════════════════════════════════════════\n\n');

cfg_mat      = cfg;
cfg_mat.mode = "matlab";
cfg_mat.output.output_dir = string(dir_mat);

origin = cd(root_dir);
try
    sim_matlab(cfg_mat);
catch ME
    cd(origin); rethrow(ME);
end
cd(origin);

%% ── 步骤2：STK 联合仿真 ─────────────────────────────────────────────
fprintf('\n══════════════════════════════════════════\n');
fprintf(' [2/3] STK 联合仿真（%d簇）\n', N_cl);
fprintf('══════════════════════════════════════════\n\n');

cfg_stk      = cfg;
cfg_stk.mode = "stk";
cfg_stk.output.output_dir = string(dir_stk);   % 绝对路径，cd 后仍正确

stk_dir = fullfile(root_dir, 'stk_sim');
origin  = cd(stk_dir);
try
    stk_constellation_sim(cfg_stk);
catch ME
    cd(origin); rethrow(ME);
end
cd(origin);

%% ── 步骤3：对比分析 ─────────────────────────────────────────────────
fprintf('\n══════════════════════════════════════════\n');
fprintf(' [3/3] MATLAB vs STK 结果对比\n');
fprintf('══════════════════════════════════════════\n\n');

csv_detail_mat = fullfile(dir_mat, sprintf('地面点过境详情_%02d簇.csv', N_cl));
csv_detail_stk = fullfile(dir_stk, sprintf('地面点过境详情_%02d簇.csv', N_cl));

% 过境窗口时间轴对比图
if isfile(csv_detail_mat) && isfile(csv_detail_stk)
    fprintf('绘制过境窗口对比图...\n');
    plot_pass_comparison(csv_detail_mat, csv_detail_stk, ...
        label_a='MATLAB J2解析', label_b='STK 精确传播', ...
        save_fig=true, output_dir=string(dir_cmp));
else
    fprintf('警告：过境详情 CSV 未找到，跳过对比图\n');
    if ~isfile(csv_detail_mat), fprintf('  缺失：%s\n', csv_detail_mat); end
    if ~isfile(csv_detail_stk), fprintf('  缺失：%s\n', csv_detail_stk); end
end

% 关键指标对比表
csv_sum_mat = fullfile(dir_mat, sprintf('地面点过境分析_%02d簇.csv', N_cl));
csv_sum_stk = fullfile(dir_stk, sprintf('地面点过境分析_%02d簇.csv', N_cl));
print_compare_table(csv_sum_mat, csv_sum_stk, N_cl, dir_cmp);

fprintf('\n对比结果已保存至：%s\n', dir_cmp);
end


% ── 内部辅助函数 ─────────────────────────────────────────────────────────

function print_compare_table(csv_mat, csv_stk, N_cl, output_dir)
% 读取两侧汇总 CSV，打印对比表并保存文本文件

arguments (Input)
    csv_mat (1,:) char
    csv_stk (1,:) char
    N_cl    (1,1) double
    output_dir (1,:) char
end

stats_mat = read_summary_csv(csv_mat);
stats_stk = read_summary_csv(csv_stk);

if isempty(stats_mat) || isempty(stats_stk)
    fprintf('汇总 CSV 读取失败，跳过对比表\n');
    if ~isfile(csv_mat), fprintf('  缺失：%s\n', csv_mat); end
    if ~isfile(csv_stk), fprintf('  缺失：%s\n', csv_stk); end
    return;
end

lines = {};
lines{end+1} = sprintf('MATLAB vs STK 过境统计对比（%d簇）', N_cl);
lines{end+1} = repmat('─', 1, 82);
lines{end+1} = sprintf('%-14s │ %5s %5s │ %8s %8s │ %8s %8s │ %8s %8s', ...
    '地面点', 'M次', 'S次', 'M时长', 'S时长', 'M均访', 'S均访', 'M最访', 'S最访');
lines{end+1} = repmat('─', 1, 82);

for gi = 1:min(numel(stats_mat), numel(stats_stk))
    m = stats_mat(gi);  s = stats_stk(gi);
    lines{end+1} = sprintf('%-14s │ %5d %5d │ %8.1f %8.1f │ %8.2f %8.2f │ %8.2f %8.2f', ...
        m.name, m.n_passes, s.n_passes, ...
        m.mean_dur_min, s.mean_dur_min, ...
        m.mean_gap_h,   s.mean_gap_h, ...
        m.max_gap_h,    s.max_gap_h);
end
lines{end+1} = repmat('─', 1, 82);
lines{end+1} = '（M=MATLAB J2解析，S=STK精确传播；时长单位min，重访间隔单位h）';

fprintf('\n');
for k = 1:numel(lines)
    fprintf('%s\n', lines{k});
end

fpath = fullfile(output_dir, sprintf('matlab_stk_对比摘要_%02d簇.txt', N_cl));
fid   = fopen(fpath, 'w', 'n', 'UTF-8');
if fid ~= -1
    for k = 1:numel(lines)
        fprintf(fid, '%s\n', lines{k});
    end
    fclose(fid);
    fprintf('对比摘要已保存：%s\n', fpath);
end
end


function stats = read_summary_csv(fpath)
% 读取地面点过境分析 CSV，返回结构体数组

arguments (Input)
    fpath (1,:) char
end

arguments (Output)
    stats (:,1) struct
end

stats = struct('name',{},'n_passes',{},'mean_dur_min',{},'mean_gap_h',{},'max_gap_h',{});
if ~isfile(fpath), return; end

fid = fopen(fpath, 'r', 'n', 'UTF-8');
if fid == -1, return; end

header_found = false;
col_name = 2; col_n = 5; col_dur = 6; col_gap_m = 8; col_gap_x = 9;

while ~feof(fid)
    raw = fgetl(fid);
    if ~ischar(raw), break; end
    line = strtrim(raw);
    if isempty(line) || startsWith(line, '='), continue; end

    if contains(line, '过境次数') && ~header_found
        cols      = strtrim(strsplit(line, ','));
        col_name  = find(strcmp(cols, '地面点名称'), 1);
        col_n     = find(contains(cols, '过境次数'), 1);
        col_dur   = find(contains(cols, '平均时长'), 1);
        col_gap_m = find(contains(cols, '平均重访'), 1);
        col_gap_x = find(contains(cols, '最大重访'), 1);
        if isempty(col_name),  col_name  = 2; end
        if isempty(col_n),     col_n     = 5; end
        if isempty(col_dur),   col_dur   = 6; end
        if isempty(col_gap_m), col_gap_m = 8; end
        if isempty(col_gap_x), col_gap_x = 9; end
        header_found = true;
        continue;
    end
    if ~header_found, continue; end

    parts = strsplit(line, ',');
    n_col = max([col_name, col_n, col_dur, col_gap_m, col_gap_x]);
    if numel(parts) < n_col, continue; end

    s.name         = strtrim(parts{col_name});
    s.n_passes     = str2double(strtrim(parts{col_n}));
    s.mean_dur_min = str2double(strtrim(parts{col_dur}));
    s.mean_gap_h   = str2double(strtrim(parts{col_gap_m}));
    s.max_gap_h    = str2double(strtrim(parts{col_gap_x}));

    if isnan(s.n_passes), continue; end
    stats(end+1, 1) = s; %#ok<AGROW>
end
fclose(fid);
end
