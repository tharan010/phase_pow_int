%%
% Suresh & Hussain 2023
% Script to perform prestimulus power analysis using specparam to dissociate periodic and aperiodic mu oscillatory activity.
% The script loads individual subject data, segments in prior to TMS onset, Hjorth transforms and decomposes neural spectral power
% using specparam. Finally exports model parameters for statistical analysis.

clc; clear;

addpath(['C:\Users\ts39233.AUSTIN\Box\SMNP_Lab\script_library\toolboxes\fooof_mat-master\fooof_mat']);
addpath(['C:\Users\ts39233.AUSTIN\Box\SMNP_Lab\script_library\toolboxes\fieldtrip-20201214\']);
ft_defaults;

sub = {'S1001','S1002','S1003','S1004','S1005','S1006','S1007','S1008','S1009','S1010','S1011','S1012','S1013','S2001','S2002','S2003','S2004','S2005','S2006','S2007','S2008','S2009','S2010'};


for i = 1:length(sub)

    subjname = sub{i};
    timepoint = {'Baseline', 'Post0','Post30'};
    phase = {'Peak', 'Trough', 'Random'};


    for t = 1:length(timepoint)

        for p =  1:length(phase)

            cd(['C:\Users\ts39233.AUSTIN\Box\SMNP_Lab\personnel\tharan\skill_phase_mep\Skill+Phase Data\',subjname]);

            chan = {'C3','FC1','FC5','CP1','CP5'};

            if isfile([subjname '_' timepoint{t} phase{p} 'MEP.eeg'])

                % Load data
                cfg=[]; % unsegmented
                cfg.dataset=[subjname '_' timepoint{t} phase{p} 'MEP.eeg']; %% for example: 001_phaseaccuracy_peak_sequence
                hdr=[subjname '_' timepoint{t} phase{p} 'MEP.vhdr'];
                cfg.channel= chan; % for a full analysis, we would load all channels : 'all'
                all_raw=ft_preprocessing(cfg);

                cfg=[];
                cfg.dataset=[subjname '_' timepoint{t} phase{p} 'MEP.vhdr'];
                cfg.trialdef.eventtype='Stimulus';
                cfg.trialdef.eventvalue='A';
                cfg.trialdef.prestim=0.510;
                cfg.trialdef.poststim=-0.010; % sjh added negative, need to rerun / update figures / stats
                cfg=ft_definetrial(cfg);
                trl=cfg.trl;
                data=ft_redefinetrial(cfg,all_raw);

                cfg=[];
                cfg.demean='yes';
                cfg.detrend='yes';
                rest=ft_preprocessing(cfg,data);

                for trl=1:length(rest.trial)
                    cent(:,trl)=rest.trial{trl}(1,:); %center
                    surr_avg(:,trl)=(rest.trial{trl}(2,:)+rest.trial{trl}(3,:)+rest.trial{trl}(4,:)+rest.trial{trl}(5,:))/4; % average

                    hjorth(:,trl)=cent(:,trl)-surr_avg(:,trl);
                    hjorth(:,trl)=detrend(hjorth(:,trl),'constant');
                    hjorth(:,trl)=detrend(hjorth(:,trl),'linear');
                end

                trialnum = length(rest.trial);
                channum = length(rest.label);

                freqs=[4:0.25:50];
                sr=5000;
                for trl=1:trialnum
                    [pxx(:,trl),f]=pwelch(hjorth(:,trl),sr/2,[],freqs,sr); % updated sr/2 to sr (sjh), need to rerun and confirm -- ts changed back to sr due to length(hjorth)
                end

                % apply fooof
                settings=struct();
                settings.max_n_peaks=4;
                settings.min_peak_height=0.1;

                freq_range=[4 50];
                for trl=1:trialnum
                    res{trl}=fooof(f,pxx(:,trl)',freq_range,settings,1); %'
                end

                % extract fooof parameters
                mu_pow = nan(25,1);
                periodic_presence = nan(25,1);
                mean_per_only = nan(25,1);
                mean_aper_only = nan(25,1);
                auc = nan(25,1);
                ap_fit = nan(25,185);
                foof = nan(25,185);
                for trl=1:trialnum

                    % aperiodic parameters
                    offset(trl)=res{trl}.aperiodic_params(1);
                    exponent(trl)=res{trl}.aperiodic_params(2);
                    fit(trl)=res{trl}.r_squared;

                    % parameters of dominant periodic component
                    for b=1:length(res{trl}.peak_params(:,1))
                        if res{trl}.peak_params(b,1) >= 8 && res{trl}.peak_params(b,1) <= 13
                            mu_pow(trl)=res{trl}.peak_params(b,2);
                            if mu_pow(trl)>0
                                periodic_presence(trl)=1;
                            else
                                periodic_presence(trl)=0;
                            end
                        end
                    end
                    mu_per_only= res{trl}.fooofed_spectrum - res{trl}.ap_fit;
                    mean_per_only(trl) = mean(mu_per_only(17:37));
                    mean_aper_only(trl) = mean(res{trl}.ap_fit(17:37));
                    auc(trl) = trapz(mu_per_only);
                    ap_fit(trl,:)=res{trl}.ap_fit';
                    foof(trl,:) = res{trl}.fooofed_spectrum;
                end
            end
            per_pow{t}.pwelch{p} = pxx;
            per_pow{t}.f{p} = f;
            per_pow{t}.phase{p}= mu_pow; %fooofed mu power
            per_pow{t}.presence{p}= periodic_presence;
            per_pow{t}.per{p} = mean_per_only; %mean periodic power
            per_pow{t}.aper{p} = mean_aper_only; %mean aperiodic power
            per_pow{t}.offset{p} = offset;
            per_pow{t}.exponent{p} = exponent;
            per_pow{t}.fit{p} = fit;
            per_pow{t}.auc{p} = auc;
            per_pow{t}.ap_fit{p} = ap_fit;
            per_pow{t}.foof{p} = foof;

            clearvars -except subjname chan t p res timepoint phase layout per_pow periodic_presence sub pxx f mu_pow periodic_presence mean_per_only mean_aper_only offset exponent fit auc ap_fit foof
        end
    end

    cd(['C:\Users\ts39233.AUSTIN\Box\SMNP_Lab\personnel\tharan\skill_phase_mep\Skill+Phase Data\',subjname]);
    save([subjname '_PeriodicPower.mat'],'per_pow','-v7.3');
    disp(['*********************' subjname 'done!! *********************']);
end
