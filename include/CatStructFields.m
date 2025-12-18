function T = CatStructFields(S,T,aField,aField_new)
  
        for k = 1:length(S)
            T(k).(aField_new)=S(k).(aField);
        end

 
    
end