function [trackResults,PathInfo]= tracking(PathInfo,settings)
%  
% codeFreqBasis      = settings.codeFreqBasis ;            %[Hz]
% codeLength         = settings.codeLength;
%  
% NumOfPath=length(channel);
%  
% TOfReadin=settings.TOfReadin;%0.001;
%  
% NumOfReadin = round(settings.samplingFreq*TOfReadin);
%  
% NumOfRecord=settings.msToProcess;
%  
% trackResults.text='';
% trackResults.absoluteSample = zeros(1, NumOfRecord);
% trackResults.numOfRead      = zeros(1, NumOfRecord);
% trackResults.codeFreq       = inf(1, NumOfRecord);    
% trackResults.codePhase      = zeros(1,NumOfRecord);    
% trackResults.acquiredFreq       = inf(1, NumOfRecord);    
% trackResults.carrPhase      = zeros(1,NumOfRecord);    
% trackResults.I_P            = zeros(1, NumOfRecord);  
% trackResults.I_E            = zeros(1, NumOfRecord);
% trackResults.I_L            = zeros(1, NumOfRecord);
% trackResults.Q_E            = zeros(1, NumOfRecord);
% trackResults.Q_P            = zeros(1, NumOfRecord);
% trackResults.Q_L            = zeros(1, NumOfRecord);
% trackResults.dllDiscr       = inf(1, NumOfRecord);     
% trackResults.dllDiscrFilt   = inf(1, NumOfRecord);     
% trackResults.pllDiscr       = inf(1, NumOfRecord);     
% trackResults.pllDiscrFilt   = inf(1, NumOfRecord);    
% 
%  
% trackResults = repmat(trackResults, 1, NumOfPath);
%  
% dataType='int16';
%  
% T=NumOfReadin/settings.samplingFreq;
% wn=settings.dllNoiseBandwidth*8*settings.dllDampingRatio...
%     /(1+4*settings.dllDampingRatio^2);
% K1code=wn^2*T;
% K2code=2*wn*settings.dllDampingRatio;
%  
% wn=settings.pllNoiseBandwidth*8*settings.pllDampingRatio...
%     /(1+4*settings.pllDampingRatio^2);
% K1carr=wn^2*T;
% K2carr=2*wn*settings.pllDampingRatio;
%  
% earlyLateSpc = settings.dllCorrelatorSpacing;
%  
% for channelNr = 1:NumOfPath
%  
%         trackResults(channelNr).text= channel(channelNr).text;
%          trackResults(channelNr).PRN     = channel(channelNr).PRN;
%   
%         fid = fopen(settings.fileName, 'rb');
%         if fid<=0
%             disp('Can not open file when tracking');
%             return;
%         end
%         fseek(fid,settings.skipNumberOfBytes,'bof');
%    
%         if settings.zeroIF==0
%             Ntmp=1;
%         else
%             Ntmp=2;
%         end
%         switch dataType
%             case 'int8'
%                 fseek(fid,round((codeLength-channel(channelNr).codePhase)/...
%                     codeFreqBasis*settings.samplingFreq)*Ntmp,'cof');
%             case 'int16'
%                 fseek(fid,round((codeLength-channel(channelNr).codePhase)/...
%                     codeFreqBasis*settings.samplingFreq*2)*Ntmp,'cof');
%         end
%       
%         remCodePhase=0;
%         remCarrPhase=0;
%         remCarrPhase1=0; 
%         reg_f=0;
%         reg_c=0;
%         
%         codeFreq=codeFreqBasis+reg_c;
%         acquiredFreq=channel(channelNr).acquiredFreq;
%    
%         PN=channel(channelNr).PN(1,:);
%      
%         hwb = waitbar(0,'Tracking...','Name',['Tracking: ',channel(channelNr).text]);
%       
%         pprn=num2str(trackResults(channelNr).PRN); 
%         for loopCnt =  1:NumOfRecord
%            
%             if mod(loopCnt,10)==0
%                 percent=num2str(round(loopCnt/NumOfRecord*100),'%02d');
%  
%                 try
%                     waitbar(loopCnt/NumOfRecord,hwb, ...
%                         ['Ch ',int2str(channelNr),' of ',int2str(NumOfPath),': ','Completed ',int2str(loopCnt*TOfReadin*1000), ...
%                         ' of ', int2str(NumOfRecord*TOfReadin*1000), ' ms']);
%                 catch
%                   
%                     disp('Progress bar closed, exiting...');
%                     return
%                 end
%             end
%            
%             trackResults(channelNr).absoluteSample(loopCnt) = ftell(fid);
%          
%             if remCodePhase>codeLength/2
%                 cpt=remCodePhase-codeLength;
%             else
%                 cpt=remCodePhase;
%             end
%             trackResults(channelNr).remCodePhase(loopCnt)=remCodePhase;
%             NumOfReadin=round((codeLength-cpt)/codeFreq*settings.samplingFreq);
%             trackResults(channelNr).numOfRead(loopCnt)=NumOfReadin;
%             t=(1:NumOfReadin)/settings.samplingFreq;
%              
%             if settings.zeroIF==0
%                 [rawSignal, samplesRead] = fread(fid,NumOfReadin,dataType);
%             else
%                 [signalTmp, samplesRead] = fread(fid,NumOfReadin*2,dataType);
%                 rawSignal=signalTmp(1:2:end)+1j*signalTmp(2:2:end);
%                 samplesRead=samplesRead/2;
%             end
%             rawSignal = rawSignal';   
%             rawSignal = rawSignal-mean(rawSignal);
%             
%             if (samplesRead ~= NumOfReadin)
%                 disp('Not able to read the specified number of samples  for tracking, exiting!')
%                 fclose(fid);
%                 return
%             end
%  
%             idx_p=mod(floor(t*codeFreq+remCodePhase),codeLength)+1;
%             idx_e=mod(floor(t*codeFreq+earlyLateSpc/2+remCodePhase),codeLength)+1;
%             idx_l=mod(floor(t*codeFreq-earlyLateSpc/2+remCodePhase),codeLength)+1;
%             promptCode=PN(idx_p);
%             earlyCode=PN(idx_e);
%             lateCode=PN(idx_l);
%         
%             trackResults(channelNr).codeFreq(loopCnt) = codeFreq;
%             trackResults(channelNr).codePhase(loopCnt)=remCodePhase;
%          
%             remCodePhase=mod(t(end)*codeFreq+remCodePhase,codeLength);
%        
%             localCarr=cos(2*pi*acquiredFreq*t+remCarrPhase)-...
%                 1j*sin(2*pi*acquiredFreq*t+remCarrPhase);
%           
%             trackResults(channelNr).acquiredFreq(loopCnt) = acquiredFreq;
%             trackResults(channelNr).carrPhase(loopCnt)=remCarrPhase;
%             trackResults(channelNr).carrPhase1(loopCnt)=remCarrPhase1; 
%             remCarrPhase=mod(2*pi*acquiredFreq*t(end)+remCarrPhase,2*pi);
%             remCarrPhase1=2*pi*acquiredFreq*t(end)+remCarrPhase1; 
%           
%             baseSignal = localCarr .* rawSignal;
%             
%             E = sum(earlyCode.*baseSignal);
%             P = sum(promptCode.*baseSignal);
%  
%             L = sum(lateCode.*baseSignal);
%  
%             carrError = atan(imag(P)/real(P))/2/pi;
%             reg_f=reg_f+K1carr*carrError;
%             carrFilter=K2carr*carrError+reg_f;
%             acquiredFreq = channel(channelNr).acquiredFreq + carrFilter;
%       
%             codeError=(abs(E)-abs(L))/(abs(E)+abs(L));
%             reg_c=reg_c+K1code*codeError;
%             codeFilter=K2code*codeError+reg_c+1/1540*carrFilter*settings.useCarrAssist; %载波环辅助
%             codeFreq=codeFreqBasis+codeFilter;
%  
%             trackResults(channelNr).dllDiscr(loopCnt)       = codeError;
%             trackResults(channelNr).dllDiscrFilt(loopCnt)   = codeFilter;
%             trackResults(channelNr).pllDiscr(loopCnt)       = carrError;
%             trackResults(channelNr).pllDiscrFilt(loopCnt)   = carrFilter;
%             trackResults(channelNr).I_E(loopCnt) = real(E);
%             trackResults(channelNr).I_P(loopCnt) = real(P);
%             trackResults(channelNr).I_L(loopCnt) = real(L);
%             trackResults(channelNr).Q_E(loopCnt) = imag(E);
%             trackResults(channelNr).Q_P(loopCnt) = imag(P);
%             trackResults(channelNr).Q_L(loopCnt) = imag(L);
%         end    
%         fclose(fid);
%         trackResults(channelNr).status  = channel(channelNr).status;        
%         
%         close(hwb);
%  
%         if any(trackResults(channelNr).PRN==[1:5,59:63])
%             trackResults(channelNr).sat_type='GEO'; 
%             trackResults(channelNr).d__type=2;
%         else
%             if any(trackResults(channelNr).PRN==[6:10,13,16,31,38:40,56])
%             trackResults(channelNr).sat_type='IGSO';  
%             trackResults(channelNr).d__type=1;
%             else
%             trackResults(channelNr).sat_type='MEO';
%             trackResults(channelNr).d__type=1;   
%             end
%         end
% end
% 使用跳峰法进行跟踪
% 伪码速率和码片长度
codeFreqBasis      = 10*1.023e6;            %[Hz]
% 通道数（或待跟踪信号数）,由 PathInfo 结构体的长度决定。
NumOfPath=length(PathInfo);
% 每次处理的数据时间长度,秒
TOfReadin=0.001;
% 每次读入文件中数据的个数(采样点数),基于采样频率和每次处理的时间长度计算
NumOfReadin = round(settings.samplingFreq*TOfReadin);
% 环路调整次数，即总的跟踪点数，基于总处理时间和每次处理的时间长度计算。
NumOfRecord=floor(settings.msToProcess*0.001*settings.samplingFreq/NumOfReadin);
% 记录跟踪结果
trackResults.text='';                                 % 标识相关信息
trackResults.absoluteSample = zeros(1, NumOfRecord);  %每个跟踪点的绝对采样点索引。
trackResults.numOfRead      = zeros(1, NumOfRecord);  %每个跟踪点的读取次数
trackResults.codeFreq       = inf(1, NumOfRecord);    % 伪码速率
trackResults.codePhase      = zeros(1,NumOfRecord);   % 伪码相位
trackResults.carrFreq       = inf(1, NumOfRecord);    % 载波频率
trackResults.carrPhase      = zeros(1,NumOfRecord);   % 载波相位
trackResults.I_P            = zeros(1, NumOfRecord);  % 各个支路的积分结果
trackResults.I_E            = zeros(1, NumOfRecord);
trackResults.I_L            = zeros(1, NumOfRecord);
trackResults.Q_E            = zeros(1, NumOfRecord);
trackResults.Q_P            = zeros(1, NumOfRecord);
trackResults.Q_L            = zeros(1, NumOfRecord);
trackResults.dllDiscr       = inf(1, NumOfRecord);     % 码环鉴相器输出
trackResults.dllDiscrFilt   = inf(1, NumOfRecord);     % 码环滤波器输出
trackResults.pllDiscr       = inf(1, NumOfRecord);     % 载波环鉴相器输出
trackResults.pllDiscrFilt   = inf(1, NumOfRecord);     % 载波环滤波器输出
% 初始化每个通道的记录，将 trackResults 复制为 NumOfPath 个通道。
trackResults = repmat(trackResults, 1, NumOfPath);
% 确定文件的数据类型
dataType='int16';
% 码环滤波器参数计算
T=NumOfReadin/settings.samplingFreq;%采样周期
%环路滤波器的自然频率（单位：rad/s），决定了滤波器的动态特性。
wn=settings.dllNoiseBandwidth*8*settings.dllDampingRatio...
    /(1+4*settings.dllDampingRatio^2);
K1code=wn^2*T;%比例增益
K2code=2*wn*settings.dllDampingRatio;%积分增益
% 载波环滤波器参数计算
wn=settings.pllNoiseBandwidth*8*settings.pllDampingRatio...
    /(1+4*settings.pllDampingRatio^2);
K1carr=wn^2*T;
K2carr=2*wn*settings.pllDampingRatio;
% 早迟鉴相器间隔
earlyLateSpc = settings.dllCorrelatorSpacing;
% 对多个通道分别进行跟踪
for channelNr = 1:NumOfPath
        % 记录相关信息
        trackResults(channelNr).text= PathInfo(channelNr).text;
        trackResults(channelNr).PRN = PathInfo(channelNr).PRN;
        % 码长
        codeLength=size(PathInfo(channelNr).PN,2);
        % 打开文件，并跳过文件中的无用信息
        fid = fopen(settings.fileName, 'rb');
        if fid<=0
            disp('Can not open file when tracking');
            return;
        end
        fseek(fid,settings.skipNumberOfBytes,'bof');
        % 舍弃部分数据
        if settings.zeroIF==0
            Ntmp=1;
        else
            Ntmp=2;
        end
        switch dataType
            case 'int8'
                fseek(fid,round((codeLength-PathInfo(channelNr).codePhase)/...
                    codeFreqBasis*settings.samplingFreq)*Ntmp,'cof');
               % fs*Rc"总处理负载"可以理解为每秒处理的数据总量
            case 'int16'
                fseek(fid,round((codeLength-PathInfo(channelNr).codePhase)/...
                    codeFreqBasis*settings.samplingFreq*2)*Ntmp,'cof');
        end
        % 初始化伪码、子载波、载波的相位
        remCodePhase=0;%剩余伪码相位
        remCarrPhase=0;%剩余载波相位
        % 初始化环路滤波器
        reg_f=0;%载波环滤波器寄存器
        reg_c=0;%码环滤波器寄存器
        % 初始化伪码速率和载波频率
        codeFreq=codeFreqBasis+reg_c;%当前伪码频率，初始化为基准频率加上码环滤波器的输出
        carrFreqBasis=PathInfo(channelNr).acquiredFreq; 
        carrFreq=carrFreqBasis;
        % 获取PN本地码
        PN=PathInfo(channelNr).PN(1,:);
        % 创建进度窗口
        hwb = waitbar(0,'Tracking...','Name',['Tracking: ',PathInfo(channelNr).text]);
        % 对单个通道进行跟踪
        for loopCnt =  1:NumOfRecord
            % 更新进度对话框——————————————————————————————————————
            if mod(loopCnt,10)==0
                try
                    waitbar(loopCnt/NumOfRecord,hwb, ...
                        ['Ch ',int2str(channelNr),' of ',int2str(NumOfPath),': ','Completed ',int2str(loopCnt*TOfReadin*1000), ...
                        ' of ', int2str(NumOfRecord*TOfReadin*1000), ' ms']);
                catch
                    % 如果进度对话框被关闭，则停止跟踪并返回
                    disp('Progress bar closed, exiting...');
                    return
                end
            end%————————————————————————————————
            % 记录数据起始位置
            trackResults(channelNr).absoluteSample(loopCnt) = ftell(fid);
            % 更新读入数据量和采样时间点
            if remCodePhase>codeLength/2
                cpt=remCodePhase-codeLength;
            else
                cpt=remCodePhase;
            end
            NumOfReadin=round((codeLength-cpt)/codeFreq*settings.samplingFreq);
            trackResults(channelNr).numOfRead(loopCnt)=NumOfReadin;
            t=(1:NumOfReadin)/settings.samplingFreq;
            % 连续读入数据
            if settings.zeroIF==0
                [rawSignal, samplesRead] = fread(fid,NumOfReadin,dataType);
            else
                [signalTmp, samplesRead] = fread(fid,NumOfReadin*2,dataType);
                rawSignal=signalTmp(1:2:end)+1j*signalTmp(2:2:end);
                samplesRead=samplesRead/2;
            end
            rawSignal = rawSignal';  %transpose vector
            rawSignal = rawSignal-mean(rawSignal);
            % 读入的数据长度不够则退出
            if (samplesRead ~= NumOfReadin)
                disp('Not able to read the specified number of samples  for tracking!')
                fclose(fid);
                break;
            end
%% 剥离载波和伪码
            % 产生伪码索引
            idx_e=mod(floor(t*codeFreq+earlyLateSpc/2+remCodePhase),codeLength)+1;
            idx_p=mod(floor(t*codeFreq+remCodePhase),codeLength)+1;
            idx_l=mod(floor(t*codeFreq-earlyLateSpc/2+remCodePhase),codeLength)+1;
            % 记录、更新伪码频率相位
            trackResults(channelNr).codePhase(loopCnt)=remCodePhase;
            trackResults(channelNr).codeFreq(loopCnt) = codeFreq;
            remCodePhase=mod(t(end)*codeFreq+remCodePhase,codeLength);
            % 产生载波
            localCarr=cos(2*pi*carrFreq*t+remCarrPhase)-...
                1j*sin(2*pi*carrFreq*t+remCarrPhase);
            % 记录载波相位、载波频率
            trackResults(channelNr).carrFreq(loopCnt) = carrFreq;
            trackResults(channelNr).carrPhase(loopCnt)=remCarrPhase;
            % 更新载波相位
            remCarrPhase=mod(2*pi*carrFreq*t(end)+remCarrPhase,2*pi);
            % 载波剥离
            baseSignal = localCarr .* rawSignal;

            
            % 首先产生即时支路，比较判断应当采用哪种伪码
            promptsubCode=PN(idx_p);
            earlysubCode=PN(idx_e);
            latesubCode=PN(idx_l);
            % 伪码和子载波剥离后进行累加
            E = sum(earlysubCode.*baseSignal);
            P = sum(promptsubCode.*baseSignal);
            L = sum(latesubCode.*baseSignal);
%% 鉴相、滤波处理
            % 载波环鉴相、环路滤波 和 调整载波频率
            carrError = atan(imag(P)/real(P))/2/pi;
            reg_f=reg_f+K1carr*carrError;
            carrFilter=K2carr*carrError+reg_f;
            carrFreq = carrFreqBasis + carrFilter;
            % 码环鉴相、环路滤波 和 调整频率
            codeError=(abs(E)-abs(L))/(abs(E)+abs(L));
            reg_c=reg_c+K1code*codeError;
            codeFilter=K2code*codeError+reg_c+1/124*carrFilter*settings.useCarrAssist; %载波环辅助
            codeFreq=codeFreqBasis+codeFilter;
           %% 记录其他一些跟踪结果
            trackResults(channelNr).dllDiscr(loopCnt)       = codeError;
            trackResults(channelNr).dllDiscrFilt(loopCnt)   = codeFilter;
            trackResults(channelNr).pllDiscr(loopCnt)       = carrError;
            trackResults(channelNr).pllDiscrFilt(loopCnt)   = carrFilter;
            trackResults(channelNr).I_E(loopCnt) = real(E);
            trackResults(channelNr).I_P(loopCnt) = real(P);
            trackResults(channelNr).I_L(loopCnt) = real(L);
            trackResults(channelNr).Q_E(loopCnt) = imag(E);
            trackResults(channelNr).Q_P(loopCnt) = imag(P);
            trackResults(channelNr).Q_L(loopCnt) = imag(L);
%                     if loopCnt>=950
%                        
%            trackResults(channelNr).LocalCode(loopCnt-250+1,:) =  [promptCode zeros(1,250000+5-length(promptCode))];
%         end
        end  
        %fclose(fid);
        close(hwb);
end
end