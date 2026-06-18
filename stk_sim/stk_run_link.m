function link_results = stk_run_link(root, scenario, sats_obj, cfg)
% STK_RUN_LINK  STK 联合仿真链路预算计算
%
% 基于 stk_sigint_sim 参考代码，对 SpaceISR 三星编队星座中
% 每个簇的 leader 星对 P1 目标点进行链路预算仿真。
%
% 流程：
%   1. 为每个目标点建立地面 Facility（侦察信号发射源）
%   2. 对每颗 leader 星建立接收机
%   3. 计算 Access，选取最大仰角窗口
%   4. 建立 CommSystem，运行链路预算
%   5. 输出 C/N、C/N₀、传播损耗时序
%
% 输入：
%   root      — STK 根对象
%   scenario  — STK 场景对象
%   sats_obj  — STK 卫星对象 cell 数组
%   cfg       (1,1) SimConfig — 仿真配置
%
% 输出：
%   link_results (1,1) struct，字段：
%     .cn_max    (1,N_cl) double  — 各簇最大 C/N（dB）
%     .cn_mean   (1,N_cl) double  — 各簇平均 C/N（dB）
%     .cn0_max   (1,N_cl) double  — 各簇最大 C/N₀（dBHz）
%     .best_el   (1,N_cl) double  — 最优窗口最大仰角（度）
%     .tables    (1,N_cl) cell    — 各簇完整链路预算数据表

arguments (Input)
    root     (1,1)
    scenario (1,1)
    sats_obj (:,1) cell
    cfg      (1,1) SimConfig
end

arguments (Output)
    link_results (1,1) struct
end

consts = Constants();

lc = cfg.link;            % LinkConfig 对象
N_cl = cfg.constellation.N_clusters;

link_results.cn_max  = NaN(1, N_cl);
link_results.cn_mean = NaN(1, N_cl);
link_results.cn0_max = NaN(1, N_cl);
link_results.best_el = NaN(1, N_cl);
link_results.tables  = cell(1, N_cl);

% 使用 P1 目标点作为发射源
gp = GroundPoints();
lat_T = gp.coords(1, 1);
lon_T = gp.coords(1, 2);

fprintf('  链路计算：目标点 P1（%.1f°N，%.1f°E）\n', lat_T, lon_T);

%% 1. 创建地面 Facility（目标发射源）
facility_name = 'LinkTarget_P1';
try
    facility = scenario.Children.Item(facility_name);
catch
    facility = scenario.Children.New(8, facility_name);   % 8 = eFacility
end
facility.Position.AssignGeodetic(lat_T, lon_T, 0);
facility.HeightAboveGround = 0.01;   % km，避免 TwoRay 模型报错

% 仰角约束
try
    el_c = facility.AccessConstraints.AddConstraint(6);
    el_c.EnableMin = true;
    el_c.Min = cfg.coverage.elev_min;
catch; end

%% 2. 创建发射机
tx_name = 'TX_SpaceISR';
try
    tx = facility.Children.Item(tx_name);
catch
    tx = facility.Children.New(60, tx_name);   % 60 = eTransmitter
end
tx_model = tx.Model;
tx_model.Frequency = lc.frequency_ghz;
tx_model.EIRP      = lc.eirp_dbw;
tx_model.DataRate  = lc.data_rate_mbps;

%% 3. 对每个簇的 leader 星运行链路预算
for ci = 1:N_cl
    % 找 leader 星对象
    sat_obj = sats_obj{ci};   % 已在 stk_build_scenario 里按簇顺序存储

    fprintf('  链路计算簇 %d/%d...', ci, N_cl);

    try
        %% 3a. 创建接收机
        rx_name = sprintf('RX_Cl%02d', ci);
        try
            rx = sat_obj.Children.Item(rx_name);
        catch
            rx = sat_obj.Children.New(61, rx_name);   % 61 = eReceiver
        end
        rx_model = rx.Model;
        rx_model.Frequency  = lc.frequency_ghz;
        rx_model.GOverT     = lc.gt_db_k;
        rx_model.AutoTrackFrequency = true;

        %% 3b. 配置 RF 环境损耗
        try
            rf_env = rx.RFEnvironment;
            rf_env.AtmosphericAbsorptionModel.Enable = lc.atmos_loss;
            rf_env.RainLossModel.Enable              = lc.rain_loss;
            rf_env.IonoFadingModel.Enable            = lc.iono_loss;
        catch; end

        %% 3c. Access 分析，选最大仰角窗口
        access = facility.GetAccessToObject(sat_obj);
        access.ComputeAccess();
        dp  = access.DataProviders.Item('Access Data');
        rpt = dp.Exec(scenario.StartTime, scenario.StopTime);
        n_win = rpt.DataSets.Count;

        if n_win == 0
            fprintf(' 无过境窗口，跳过\n');
            continue;
        end

        % 找最大仰角窗口
        best_el  = -Inf;
        best_t0  = scenario.StartTime;
        best_t1  = scenario.StopTime;
        for wi = 1:n_win
            t0_w = char(rpt.DataSets.GetDataSetByName('Start Time').GetValues().Item(wi-1));
            t1_w = char(rpt.DataSets.GetDataSetByName('Stop Time').GetValues().Item(wi-1));
            try
                aer_dp  = facility.DataProviders.Item('AER Data');
                aer_grp = aer_dp.Group.Item(sat_obj.InstanceName);
                aer_rpt = aer_grp.ExecElements(t0_w, t1_w, 10, {'Elevation'});
                els = aer_rpt.DataSets.GetDataSetByName('Elevation').GetValues();
                max_el_w = -Inf;
                for ei = 0:els.Count-1
                    max_el_w = max(max_el_w, double(els.Item(ei)));
                end
                if max_el_w > best_el
                    best_el = max_el_w;  best_t0 = t0_w;  best_t1 = t1_w;
                end
            catch
                best_t0 = t0_w;  best_t1 = t1_w;  best_el = 0;
            end
        end

        %% 3d. 创建 CommSystem
        cs_name = sprintf('LinkCS_Cl%02d', ci);
        try, scenario.Children.Item(cs_name).Unload(); catch; end
        cs = scenario.Children.New(33, cs_name);   % 33 = eCommSystem

        ctx_name = sprintf('CTX_Cl%02d', ci);
        crx_name = sprintf('CRX_Cl%02d', ci);
        try, scenario.Children.Item(ctx_name).Unload(); catch; end
        try, scenario.Children.Item(crx_name).Unload(); catch; end

        const_tx = scenario.Children.New(30, ctx_name);
        const_tx.Objects.Add(tx);
        const_rx = scenario.Children.New(30, crx_name);
        const_rx.Objects.Add(rx);
        cs.Transmitters.Add(const_tx);
        cs.Receivers.Add(const_rx);

        %% 3e. 运行链路预算
        root.CurrentScenario.SetTimePeriod(best_t0, best_t1);
        root.Rewind();

        try
            lb_dp = cs.DataProviders.Item('Link Information');
            sim_step = cfg.timespan.time_step;
            lb_rpt = lb_dp.ExecElements(best_t0, best_t1, sim_step, ...
                {'Time (UTCG)', 'Range (km)', 'C/N (dB)', ...
                 'Free Space Loss (dB)', 'Prop Loss (dB)'});

            n = lb_rpt.DataSets.GetDataSetByName('C/N (dB)').GetValues().Count;
            cn_arr = zeros(n, 1);
            cn_vals = lb_rpt.DataSets.GetDataSetByName('C/N (dB)').GetValues();
            for ki = 1:n
                cn_arr(ki) = double(cn_vals.Item(ki-1));
            end

            link_results.cn_max(ci)  = max(cn_arr);
            link_results.cn_mean(ci) = mean(cn_arr);
            link_results.cn0_max(ci) = max(cn_arr) + 10*log10(lc.bandwidth_mhz * 1e6);
            link_results.best_el(ci) = best_el;

            fprintf(' 完成  最大C/N=%.1f dB  最大仰角=%.1f°\n', ...
                    link_results.cn_max(ci), best_el);
        catch ME
            fprintf(' 链路预算失败：%s\n', ME.message);
        end

    catch ME
        fprintf(' 出错：%s\n', ME.message);
    end
end

%% 4. 打印摘要
fprintf('\n  ── 链路预算汇总 ──\n');
fprintf('  %-8s  %8s  %8s  %8s\n', '簇', '最大C/N', '平均C/N', '最大仰角');
for ci = 1:N_cl
    fprintf('  C%02d       %6.1f dB  %6.1f dB  %6.1f°\n', ci, ...
        link_results.cn_max(ci), link_results.cn_mean(ci), link_results.best_el(ci));
end
end
