function inst_phase = phase_accuracy(subID)

    % sjh and ts checked on 2/13/2023 - all good 

    addpath('C:/Users/ts39233.AUSTIN/Box/SMNP_Lab/script_library/toolboxes/fieldtrip-20201214');
    addpath('C:/Users/ts39233.AUSTIN/Box/SMNP_Lab/script_library/functions/downloaded');
    targettime=15000; % samples = 5 samples per ms x 1000 x 6 = 30000 / 2 = 15000

    chan={'C3','FC1','FC5','CP1','CP5'}; % left motor 
    ft_defaults; 
    subjname=subID;
    phase = {'Peak', 'Trough', 'Random'};
%     phase = {'Random'}

    cd(['C:\Users\ts39233.AUSTIN\\Box\SMNP_Lab\personnel\tharan\skill_phase_mep\Skill+Phase Data\' subjname]);

    for p = 1:numel(phase)
    cfg=[]; % unsegmented 
    cfg.dataset=[subjname '_' phase{p} 'Accuracy.eeg']; %% for example: 001_phaseaccuracy_peak_sequence
    hdr=[subjname '_' phase{p} 'Accuracy.vhdr'];
    cfg.channel= chan; % for a full analysis, we would load all channels : 'all'
    all_raw=ft_preprocessing(cfg);

    cfg=[]; %segment
    cfg.dataset=[subjname '_' phase{p} 'Accuracy.vhdr'];
    cfg.trialdef.eventtype='Stimulus'; % change these to match sent markers as needed, can find this in .vmrk file
    cfg.trialdef.eventvalue='A';
    cfg.trialdef.prestim=3.0; % seconds
    cfg.trialdef.poststim=3.0;
    cfg=ft_definetrial(cfg);
    trl=cfg.trl;
    seg=ft_redefinetrial(cfg,all_raw);

    cfg=[]; %demean and detrend
    cfg.demean='yes';
    cfg.detrend='yes';
    raw=ft_preprocessing(cfg,seg);
    trialnum=length(raw.trial);

    % hjorth + demean / detrend 
    for i=1:trialnum 

        cent(:,i)=raw.trial{i}(1,:);
        surr_avg(:,i)=(raw.trial{i}(2,:) + raw.trial{i}(3,:) + raw.trial{i}(4,:) + raw.trial{i}(5,:)) / 4;

        hjorth(:,i)=cent(:,i) - surr_avg(:,i); 
        hjorth(:,i)=detrend(hjorth(:,i),'constant');
        hjorth(:,i)=detrend(hjorth(:,i),'linear'); 
    end

    % filter into mu range 
    filter_signal = ft_preproc_bandpassfilter(hjorth',5000,[8 13],[], 'fir','twopass');
    filt=filter_signal';

    % hilbert transform
    for i=1:trialnum
        phase_sig(:,i)=angle(hilbert(filt(:,i)));
    end

    % get data to plot
    inst_phase(1:trialnum,p)=phase_sig(targettime,:)' + (pi/2);

    clearvars -except subjname chan p phase inst_phase targettime

    % demean and detrend raw annd filt data 
    % for i=1:trialnum
    %     raw_short(:,i)=detrend(hjorth(targettime-2500:targettime+2500,i),'constant'); % hjorth transformed at all freq
    %     raw_short(:,i)=detrend(hjorth(targettime-2500:targettime+2500,i),'linear');    
    %     
    %     filt_short(:,i)=detrend(filt(targettime-2500:targettime+2500,i),'constant');  % filtered datat i.e., mu range
    %     filt_short(:,i)=detrend(filt(targettime-2500:targettime+2500,i),'linear');    
    % end
    % 
    % raw_mean=mean(raw_short,2);
    % filt_mean=mean(filt_short,2);
    % 
    % raw_sem=std(raw_short,0,2)/sqrt(trialnum);
    % filt_sem=std(filt_short,0,2)/sqrt(trialnum);

    save([subjname '_' phase{p} '_angles.mat'],'inst_phase','-v7.3');
    
    end
    
    figure();
    subplot(1,3,1)
    polarhistogram(inst_phase(:,1),30)
    subplot(1,3,2)
    polarhistogram(inst_phase(:,2),30)
    subplot(1,3,3)
    polarhistogram(inst_phase(:,3),30)
end

