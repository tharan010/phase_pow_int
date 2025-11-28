%% Suresh & Hussain 2023
%% MEP Analysis (Skill + Phase)
% Script to import, analyze and calculate peak-to-peak MEP amplitudes

% sjh and ts checked together on 2/13/2023 - all good 

% housekeeping
clc;clearvars;
basedir='C:/Users/ts39233.AUSTIN/Box';
addpath([basedir '/SMNP_Lab/script_library/toolboxes/fieldtrip-20201214']);
addpath([basedir '/SMNP_Lab/script_library/functions/downloaded']);
ft_defaults;

sub = {'S1001','S1002','S1003','S1004','S1005','S1006','S1007','S1008','S1009','S1010','S1011','S1012','S1013','S2001','S2002','S2003','S2004','S2005','S2006','S2007','S2008','S2009','S2010'};


for i = 1:length(sub) 
    
    % specify channels to load and subject name
    chan = {'C3','FC1','FC5','CP1','CP5','EMG1'};
    subjname=sub{i}
    condition='Baseline'; % added by sjh for clarity
    
    % reading in the data, not processing it in any way
    cd(['C:\Users\ts39233.AUSTIN\Box\SMNP_Lab\personnel\tharan\skill_phase_mep\Skill+Phase Data\' sub{i}]);
    
    % looping across time points and phase, analyze the mep data
    timepoint = {'Baseline', 'Post0', 'Post30'};
    phase = {'Peak', 'Trough', 'Random'};
    colors = ['r' 'b' 'g'];
    
    % preallocate variable to save all mean meps and plot
    all_mep=nan(numel(phase),numel(timepoint));
    
    for t = 1 %1:length(timepoint)
    
        for p =  1:length(phase)
                % load data
                cfg = [];
                cfg.dataset=[subjname '_' timepoint{t} phase{p} 'MEP.eeg'];
                hdr=[subjname '_' timepoint{t} phase{p} 'MEP.vhdr'];
                cfg.channel=chan;
                all_raw=ft_preprocessing(cfg);
        
                % segment data relative to TMS pulse
                cfg=[];
                cfg.dataset=[subjname '_' timepoint{t} phase{p} 'MEP.vhdr'];
                cfg.trialdef.eventtype='Stimulus'; % change these to match sent markers as needed
                cfg.trialdef.eventvalue='A';
                cfg.trialdef.prestim=0.100; 
                cfg.trialdef.poststim=0.100; 
                cfg=ft_definetrial(cfg);
                trl=cfg.trl;
                seg=ft_redefinetrial(cfg,all_raw);
        
                % select emg channels
                cfg=[];
                cfg.channel='EMG1';
                emg=ft_selectdata(cfg,seg);
        
                % demean, detrend, reformat
                cfg=[];
                cfg.demean='yes';
                cfg.detrend='yes';
                emg=ft_preprocessing(cfg,emg);
                trialnum=length(emg.trial);
        
                for k = 1:trialnum
                    sig(:,k) = emg.trial{k}(1,:);
                end
     
                % subtract any remaining baseline offset
                prestim_emg=mean(sig(1:100,:),1);
                for k = 1:trialnum
                    sig(:,k)=sig(:,k) - prestim_emg(k);
                end

                %% select mep analysis window
                plot(sig);
                pause;
                win=input('Enter MEP window time points [x1 x2]: ');
                load([subjname '_' condition '_mep_win.mat']);
                mep_only=sig(win(1):win(2),:);
        
                %% %view MEPs within the selected window
                figure;
                for trl=1:trialnum
                    subplot(5,5,trl)
                    plot(mep_only(:,trl));
                    title(['Trial ' num2str(trl)]);
                end
                pause;
                bad_mep=input('Enter bad trial indices: ');

                %%
%                 figure; % added by sjh to view full MEP trace within the selected window
%                 for trl=1:trialnum
%                     subplot(5,5,trl);
%                     plot(sig(:,trl)); hold on;
%                     xline(win(1)); xline(win(2)); % add vertical lines indicating mep window limits
%                 end
%                 pause; 
%                 close all;

                %% calculate background emg
                cfg=[];
                cfg.latency=[-0.100 -0.025];
                cfg.channel='EMG1';
                bemg=ft_selectdata(cfg,seg);  

                % demean and detrend
                cfg=[];
                cfg.demean='yes';
                cfg.detrend='yes';
                cfg.dftfilter='yes';
                cfg.dftfreq=[30 60 90 120 150 180];
                bkg_emg = ft_preprocessing(cfg,bemg);

                %% % calculate mep amplitudes (sjh: removed conversion to mV for simplicity)
                for trl=1:trialnum
                    mep_amplitude(trl)=max(mep_only(:,trl))-min(mep_only(:,trl)); % microvolts
                end
                
%                 figure(3);
%                 identify meps with bemg that have peak-to-peak values of > 50 uV
                for trl=1:size(sig,2)
%                     plot(bkg_emg.trial{trl}(1,:)); hold on; yline(-25); yline(25); ylim([-30 30]); 
                    bemg_val(trl)=rms(bkg_emg.trial{trl}(1,:));
%                     title([phase{p} ' ' num2str(trl)]);
%                     bad_bkg(trl)=input('Enter 1 if bad trial, 0 if not: ');
%                     clf(figure(3));
%                     pause;
                end
                close all
%                 bad_emg=find(bad_bkg==1);
                bad_emg = [];

                % identify meps that do not correlate with mean signal (added by sjh)
                avg=mean(mep_only,2);
                for trl=1:trialnum
                    rho(trl)=corr(mep_only(:,trl),avg,'tail','right');
                end
                bad_corr=find(rho<0.4);
        
                % remove bad meps (added by sjh)
                all_bad=union(union(bad_emg,bad_corr),bad_mep);
                mep_amplitude(all_bad)=nan;
                bemg_val(all_bad)=nan; 
        
                % combine all good meps into single structure (added by sjh)
                mep{t}.phase{p}=mep_amplitude;
                all_mep(p,t)=mean(log(mep_amplitude)); % currently there is a natural log here to reduce positive skew of meps
                mep{t}.bemg{p}=bemg_val;

                clearvars -except subjname basedir chan condition all_mep t p timepoint phase colors mep sub bemg_val win
        end
    
    end
    
    %% save all mep data
%     cd([uigetdir]);
    save([subjname '_' condition '_avg_meps.mat'],'all_mep','-v7.3');
%     save([subjname '_' condition '_bemg.mat'],'back_emg'); 
    save([subjname '_' condition '_mep_win.mat'],'win','-v7.3');
    save([subjname '_' condition '_meps.mat'],'mep','-v7.3');
    
%     %% plot mean meps across time points
%     figure;
%     for p=1:3
%         plot(1:3,all_mep(p,:),'color',colors(p),'LineWidth',2); hold on;
%     end
%     legend(phase);
%     set(gca,'XTick',[1 2 3]);
%     set(gca,'XTickLabel',{'baseline' 'post0' 'post30'});

end