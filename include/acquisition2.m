function [acqResults] = acquisition2(fid,settings)
 
fseek(fid, round(settings.skipNumberOfBytes), 'bof');
 
load B3I_PRN.mat B3I_PRN;
PN=B3I_PRN;
clear B3I_PRN;
 
codeFreqBasis      = settings.codeFreqBasis ;            %[Hz]
codeLength         = settings.codeLength;
 
samplesPerCode = round(settings.samplingFreq / ...
                        codeFreqBasis*codeLength);
samplesPerCode=round(samplesPerCode/2)*2;
 
AllSamples=samplesPerCode*settings.integralTime;
 
dataType='int16';
if settings.zeroIF==0
    signal1 = fread(fid,AllSamples,dataType);
else
    signalTmp = fread(fid,AllSamples*2,dataType);
    signal1 = signalTmp(1:2:end)+1j*signalTmp(2:2:end);
end
signal1 = signal1-mean(mean(signal1));
signal1 = reshape(signal1,samplesPerCode,settings.integralTime);
signal1 = signal1';
signal2=[signal1 zeros(1,AllSamples)]; 
t=(0:samplesPerCode-1)/settings.samplingFreq;
t2=(0:2*samplesPerCode-1)/settings.samplingFreq;
 
step_0=250;   
numberOfFrqBins = round(settings.acqSearchBand *1000/step_0) + 1;
 
results1=zeros(numberOfFrqBins, samplesPerCode);
results2=zeros(numberOfFrqBins, samplesPerCode*2);

 
frqBins=zeros(1, numberOfFrqBins);
 
acqResults.carrFreq=zeros(1, 63);
acqResults.codePhase=zeros(1, 63);
acqResults.peakMetric=zeros(1, 63);
acqResults.psRatio=zeros(1, 63);
acqResults.biaozhi = zeros(1, 63);

fprintf('(');
 
for PRN = settings.acqSatelliteList
  
    Codes=PN(PRN,:);
    index=mod(fix(t*codeFreqBasis),codeLength)+1;
    Codes=Codes(index);
    Codes2=[Codes -Codes];    
     
    CodeFreqDom = conj(fft(Codes));
    CodeFreqDom2 = conj(fft(Codes2)); 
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
        
        for i=1:settings.integralTime
            
            Q1      = sinCarr .* signal1(i,:);
            I1      = cosCarr .* signal1(i,:);
            Q2      = sinCarr2 .* signal2(i,:); 
            I2      = cosCarr2 .* signal2(i,:); 
             
            IQfreqDom1 = fft(I1 - 1j*Q1);
            IQfreqDom2 = fft(I2 - 1j*Q2);
 
            convCodeIQ1 = IQfreqDom1 .* CodeFreqDom;
            convCodeIQ2 = IQfreqDom2 .* CodeFreqDom2; 
          
            acqRes1 = ifft(convCodeIQ1);
            acqRes2 = ifft(convCodeIQ2);
           
            restmp(i,:)=acqRes1;
            restmp2(i,:)=acqRes2;
        end
    
        resmax1=0;
        resmax2=0;

        for i=1:2^(settings.integralTime-1)
            a=dec2bin(i-1,settings.integralTime);
            b=(-1).^double(a-'0');
            res1=abs(b*restmp(:,:)).^2;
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
 %捕获的相关峰结果图
    frq=settings.IF-(settings.acqSearchBand/2) * 1000 : step_0 : settings.IF+(settings.acqSearchBand/2) * 1000;
    code1=(1:length(signal1(1,:)))*codeFreqBasis/settings.samplingFreq;
%     code1=(length(signal1(1,:))/20:length(signal1(1,:))*11/200)*codeFreqBasis/settings.samplingFreq;
%     code2=(1:length(signal2(1,:)))*codeFreqBasis/settings.samplingFreq;
    figure(1);
%     subplot(1,2,1);
    mesh(code1,frq,results1);
%     plot(code1,results1(21,:));
%     xlabel('Code phase/chip');
%     ylabel('Amplitude');  
%     xlim([100,115]);
    xlabel('Code phase/chip');
    ylabel('f/Hz');
    zlabel('Amplitude');
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%





    max2=[max(max(abs(results1(:,:))))  max(max(abs(results2(:,:)))) ];
    peakmax=max(max2);
    flag=find(max2==peakmax);
    flag = flag(1);
    switch flag
        case 1
        results=results1(:,end:-1:1);
        case 2
        results=results2(:,end:-1:samplesPerCode+1);
    end
    peakSize= max(max(results));
    [carrFreq,codePhase]=find(results==peakSize);

     
    codePhase=codePhase(1); 
    carrFreq=carrFreq(1);
 
    acqResults.peakMetric(PRN) = peakSize;
  
    samplesPerCodeChip=round(settings.samplingFreq /codeFreqBasis);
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
    restmp=results(carrFreq,codePhaseRange);
    secondPeakSize=max(restmp);
     
    acqResults.psRatio(PRN)=peakSize/secondPeakSize;
  
    if (peakSize/secondPeakSize) > settings.acqThreshold
   
        fprintf('%02d ', PRN);

         
        if (flag==1)||(flag==2)
            acqResults.codePhase(PRN) = codePhase/samplesPerCode*codeLength;
        else
            error('some thing is wrong!');
        end
        
 
        data_len=1;  
        if settings.zeroIF==0
            Ntmp=1;
        else
            Ntmp=2;
        end  
        switch dataType
            case 'int8'
                fseek(fid,settings.skipNumberOfBytes+...
                    round((codeLength-acqResults.codePhase(PRN))/...
                    codeFreqBasis*settings.samplingFreq)*Ntmp,'bof');
            case 'int16'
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
         step=50; 
         band=1000;
   
        freq_b=settings.IF-(settings.acqSearchBand/2)*1000+step_0*(carrFreq-1)-band/2;
 
        resCarrFreq=zeros(1,band/step+1);
        for i=1:band/step+1 
            tmpIF=freq_b+(i-1)*step;
            tmpRes=zeros(settings.integralTime,1);
            for j=1:settings.integralTime
                sinCarr = sin(tmpIF*t*2*pi+0.753744799598081);
                cosCarr = cos(tmpIF*t*2*pi+0.753744799598081);
                I=sum(cosCarr.*signalP(j,:).*Codes);
                Q=sum(sinCarr.*signalP(j,:).*Codes);
                tmpRes(j)=I-1j*Q;
            end
 
            resmax1=0;
            for it=1:2^(settings.integralTime-1)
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