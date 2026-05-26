/* @SQLines(Filename - tmp608o5ra_.sql:19, type - indexes) */
CREATE INDEX IX_AIS_AlertType_KL_AlertStatus_DefaultAlert ON AIS_AlertType_KL(AlertStatus,DefaultAlert);


/* @SQLines(Filename - tmp608o5ra_.sql:25, type - indexes) */
CREATE INDEX IX_AIS_AlertType_KL_AlertStatus_AlertName ON AIS_AlertType_KL(AlertStatus,AlertName) 

/* @SQLines(Filename - tmp608o5ra_.sql:31, type - indexes) */
CREATE INDEX IX_DeviceConfigType_KL_CommandType_RowStatus ON DeviceConfigType_KL(CommandType,RowStatus);


/* @SQLines(Filename - tmp608o5ra_.sql:38, type - indexes) */
CREATE INDEX IX_AIS_AlertType_MH_AlertStatus_AlertName ON AIS_AlertType_MH(AlertStatus,AlertName) 

/* @SQLines(Filename - tmp608o5ra_.sql:44, type - indexes) */
CREATE INDEX IX_GlobalSettingParam_GS_ID_Onboarded_RecordStatus_GSP_Status ON GlobalSettingParam(GS_ID,Onboarded,RecordStatus,GSP_Status) 

/* @SQLines(Filename - tmp608o5ra_.sql:50, type - indexes) */
CREATE INDEX IX_ClientGlobalSettingParamValue_Onboarded ON ClientGlobalSettingParamValue(Onboarded) 

/* @SQLines(Filename - tmp608o5ra_.sql:56, type - indexes) */
CREATE INDEX IX_GlobalSettingParam_Onboarded ON GlobalSettingParam(Onboarded) 

/* @SQLines(Filename - tmp608o5ra_.sql:62, type - indexes) */
CREATE INDEX IX_DeviceConfigType_MH_CommandType_RowStatus ON DeviceConfigType_MH(CommandType,RowStatus);
