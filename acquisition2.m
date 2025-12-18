function [acqResults] = acquisition2(fid,settings)
 
fseek(fid, round(settings.skipNumberOfBytes), 'bof');
 %加载本地�?
load B3I_PRN.mat B3I_PRN;
PN=B3I_PRN;
clear B3I_PRN;
 %重新定义码长码�?�率
codeFreqBasis      = settings.codeFreqBasis ;            %[Hz]
codeLength         = settings.codeLength;
 %计算每一个码片的相位（采样点�?
samplesPerCode = round(settings.samplingFreq / ...
                        codeFreqBasis*codeLength);
samplesPerCode=round(samplesPerCode/2)*2;
 %码相�?*积分时间（多少个prn码周期）
AllSamples=samplesPerCode*settings.integralTime;
 
dataType='int16';
%判断是否零中频（接收到零中频时会下变频到基带，接收到非零中频会下变频到对应的中频�?
if settings.zeroIF==0 %非零中频
    signal1 = fread(fid,AllSamples,dataType);
else %零中�?
    signalTmp = fread(fid,AllSamples*2,dataType);
    signal1 = signalTmp(1:2:end)+1j*signalTmp(2:2:end);
end
% plot(abs(fft(signal1)));
% 计算整个矩阵�?有元素的平均值�?�对于二维矩阵�?�言，这相当于求出所有元素的总平均�?��??
signal1 = signal1-mean(mean(signal1));%去除直流分量

%每一列代表了�?个完整的PRN码周期，而每�?行包含了来自不同PRN码周期但在相同相对位置的样本�?
signal1 = reshape(signal1,samplesPerCode,settings.integralTime);%接收的信�?
signal1 = signal1';
signal2=[signal1 zeros(1,AllSamples)]; 
t=(0:samplesPerCode-1)/settings.samplingFreq;
t2=(0:2*samplesPerCode-1)/settings.samplingFreq;
 
step_0=250;  
%将捕获带宽根据步长分成numberOfFrqBins个频�?
numberOfFrqBins = round(settings.acqSearchBand *1000/step_0) + 1;
 
results1=zeros(numberOfFrqBins, samplesPerCode);
results2=zeros(numberOfFrqBins, samplesPerCode*2);

 %储存混频后的频率
frqBins=zeros(1, numberOfFrqBins);
 
acqResults.carrFreq=zeros(1, 63);
acqResults.codePhase=zeros(1, 63);
acqResults.peakMetric=zeros(1, 63);
acqResults.psRatio=zeros(1, 63);
acqResults.biaozhi = zeros(1, 63);

fprintf('(');
 %以卫星号为外层循环，遍历
for PRN = settings.acqSatelliteList
  %本地prn-----------------------------------------
    Codes=PN(PRN,:);
    index=mod(fix(t*codeFreqBasis),codeLength)+1;
    Codes=Codes(index);%本地�?
    Codes2=[Codes -Codes];    
   %卷积和相关差�?个负号（在频域是取共轭）  
    CodeFreqDom = conj(fft(Codes));
    CodeFreqDom2 = conj(fft(Codes2)); 
    %根据索引遍历整个搜索带宽，模拟本地载�?----------------------
    for frqBinIndex = 1:numberOfFrqBins
        
        frqBins(frqBinIndex) = settings.IF- ...
                                (settings.acqSearchBand/2) * 1000 + ...
                                step_0* (frqBinIndex - 1);
       
        sinCarr = sin(frqBins(frqBinIndex)*t*2*pi);
        cosCarr = cos(frqBins(frqBinIndex)*t*2*pi);
        sinCarr2 = sin(frqBins(frqBinIndex)*t2*2*pi); 
        cosCarr2 = cos(frqBins(frqBinIndex)*t2*2*pi); 
        restmp=zeros(settings.integralTime,samplesPerCode);
        restmp2=zeros(settings.integralTime,samplesPerCode*2);
        
        for i=1:settings.integralTime %循环遍历每个积分时间段（即每个PRN码周期）
            %剥离载波
            Q1      = sinCarr .* signal1(i,:);
            I1      = cosCarr .* signal1(i,:);
            Q2      = sinCarr2 .* signal2(i,:); 
            I2      = cosCarr2 .* signal2(i,:); 
             %转到频域
            IQfreqDom1 = I1 - 1j*Q1;
            IQfreqDom1 = fft(IQfreqDom1);
            IQfreqDom2 = fft(I2 - 1j*Q2);
 
            convCodeIQ1 = IQfreqDom1 .* CodeFreqDom;
            convCodeIQ2 = IQfreqDom2 .* CodeFreqDom2; 
          %将调制后的结果转回时�?
            acqRes1 = ifft(convCodeIQ1);
            acqRes2 = ifft(convCodeIQ2);
           %保存结果
            restmp(i,:)=acqRes1;
            restmp2(i,:)=acqRes2;
        end
    
        resmax1=0;
        resmax2=0;
%NH�?
        for i=1:2^settings.integralTime-1
           %将i-1转换为长度为settings.integralTime的二进制数组
            a=dec2bin(i-1,settings.integralTime);
            %转换�?1�?-1的形�?
            b=(-1).^double(a-'0');%将二进制字符串中的字�? '0' �? '1' 转换为数�? 0 �? 1�?
            res1=abs(b*restmp(:,:)).^2;%将数�? 0 �? 1 分别转换�? -1 �? 1
            if max(res1)>resmax1
                resmax1=max(res1);
                acqRes1=res1;
            end
            res2=abs(b*restmp2(:,:)).^2;
            if max(res2)>resmax2
                resmax2=max(res2);
                acqRes2=res2;
            end
        end
        
        results1(frqBinIndex, :) = acqRes1;
        results2(frqBinIndex, :) = acqRes2;
    end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%      %捕获的相关峰结果�?
%         frq=settings.IF-(settings.acqSearchBand/2) * 1000 : step_0 : settings.IF+(settings.acqSearchBand/2) * 1000;
%         code1=(1:length(signal1(1,:)))*codeFreqBasis/settings.samplingFreq;
%     %     code1=(length(signal1(1,:))/20:length(signal1(1,:))*11/200)*codeFreqBasis/settings.samplingFreq;
%     %     code2=(1:length(signal2(1,:)))*codeFreqBasis/settings.samplingFreq;
%         figure(1);
%     %     subplot(1,2,1);
%         mesh(code1,frq,results1);
%     %     plot(code1,results1(21,:));
%     %     xlabel('Code phase/chip');
%     %     ylabel('Amplitude');  
%     %     xlim([100,115]);
%         xlabel('Code phase/chip');
%         ylabel('f/Hz');
%         zlabel('Amplitude');
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%



   %第一�? max 操作沿列方向找到每行的最大�?�，第二�? max 操作在这组最大�?�中找到全局�?大�?��??
    max2=[max(max(abs(results1(:,:))))  max(max(abs(results2(:,:)))) ];
    %max2 是一个包含两个元素的向量，分别对�? results1 �? results2 的最大绝对�?��??
    peakmax=max(max2);
    flag=find(max2==peakmax);
    % 找到�?大�?�及其位�?
    %[peakmax, flag] = max(max2);
    flag = flag(1);
    switch flag
        case 1
            %�? results1 的列顺序反转（从�?后一列到第一列）�?
        results=results1(:,end:-1:1);
        case 2
            %�? results2 的列顺序反转，但只反转到 samplesPerCode + 1 �?
        results=results2(:,end:-1:samplesPerCode+1);
    end
    peakSize= max(max(results));
    [carrFreq,codePhase]=find(results==peakSize);

     
    codePhase=codePhase(1); 
    carrFreq=carrFreq(1);
 %将最大峰值存�?
    acqResults.peakMetric(PRN) = peakSize;
  %每个码片对应的采样点�?
    samplesPerCodeChip=round(settings.samplingFreq /codeFreqBasis);
    %避免在寻找次高峰时�?�虑主峰附近的点�?
    excludeRangeIndex1 = codePhase - samplesPerCodeChip*2;
    excludeRangeIndex2 = codePhase + samplesPerCodeChip*2;
    if excludeRangeIndex1 < 2
        codePhaseRange = excludeRangeIndex2 : ...
                          (samplesPerCode + excludeRangeIndex1);
                         
    elseif excludeRangeIndex2 >= samplesPerCode
        codePhaseRange = (excludeRangeIndex2 - samplesPerCode) : ...
                         excludeRangeIndex1;
    else
        codePhaseRange = [1:excludeRangeIndex1, ...
                          excludeRangeIndex2 : samplesPerCode];
    end
    %提取第carrFreq行，codePhaseRange范围码相位的数据
    restmp=results(carrFreq,codePhaseRange);
    %次高�?
    secondPeakSize=max(restmp);
     %�?高峰与次高峰的比�?
    acqResults.psRatio(PRN)=peakSize/secondPeakSize;
    %判断主峰与次高峰的比值是否超过了设定的捕获阈�? (settings.acqThreshold)
    %如果超过，则认为成功捕获到了信号，并打印对应的PRN编号�?
    if (peakSize/secondPeakSize) > settings.acqThreshold
   
        fprintf('%02d ', PRN);

         
        if (flag==1)||(flag==2)
            %�? codePhase 转换为相对于整个码长的比例形式�??
            acqResults.codePhase(PRN) = codePhase/samplesPerCode*codeLength;
        else
            error('some thing is wrong!');
        end
        
 
        data_len=1;  
        if settings.zeroIF==0
            Ntmp=1;%处理实数数据�?
        else
            Ntmp=2;%处理复数IQ数据�?
        end  
        switch dataType
            case 'int8'
                fseek(fid,settings.skipNumberOfBytes+...
                    round((codeLength-acqResults.codePhase(PRN))/...
                    codeFreqBasis*settings.samplingFreq)*Ntmp,'bof');
            case 'int16'
                %round(...):计算从当前码相位到下�?个PRN周期起始位置的样本数，并四舍五入�?
                %* Ntmp：根据是否使用零中频配置调整步长�?
                %将文件指针移动到下一个PRN周期
                fseek(fid,settings.skipNumberOfBytes+...
                    round((codeLength-acqResults.codePhase(PRN))/...
                    codeFreqBasis*settings.samplingFreq*2)*Ntmp,'bof');
        end
        if settings.zeroIF==0
             signalP = fread(fid,AllSamples*data_len,dataType);
        else
            signalTmp = fread(fid,AllSamples*data_len*2,dataType);
            signalP = signalTmp(1:2:end)+1j*signalTmp(2:2:end);
        end

         signalP=signalP';
         t=(0:1*samplesPerCode-1)/settings.samplingFreq;
         step=50; %频率搜索的步�?
         band=1000;%频率搜索的�?�带�?
   %根据当前频率的索引，确定搜索频率的起始�??
        freq_b=settings.IF-(settings.acqSearchBand/2)*1000+step_0*(carrFreq-1)-band/2;
 
        resCarrFreq=zeros(1,band/step+1);
        for i=1:band/step+1 
            tmpIF=freq_b+(i-1)*step;
            tmpRes=zeros(settings.integralTime,1);
            for j=1:settings.integralTime
                sinCarr = sin(tmpIF*t*2*pi+0.753744799598081);
                cosCarr = cos(tmpIF*t*2*pi+0.753744799598081);
                I = cosCarr.*signalP(j,:);
                I=sum(cosCarr.*signalP(j,:).*Codes);
                Q=sum(sinCarr.*signalP(j,:).*Codes);
                tmpRes(j)=I-1j*Q;
            end
 
            resmax1=0;
            for it=1:2^settings.integralTime-1
                a=dec2bin(it-1,settings.integralTime);
                b=(-1).^double(a-'0');
                res1=abs(b*tmpRes).^2;
                if max(res1)>resmax1
                    resmax1=max(res1);
                end
            end
            resCarrFreq(i)=resmax1;
        end
         carr=find(max(resCarrFreq)==resCarrFreq);
 
         acqResults.carrFreq(PRN) =freq_b+(carr-1)*step;
         acqResults.biaozhi(PRN) = 1;
    else
   
        fprintf('. ');

    end
end
fprintf(')\n');

end