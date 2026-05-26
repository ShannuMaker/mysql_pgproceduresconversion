-- SQLINES FOR EVALUATION USE ONLY (14 DAYS)
CREATE OR REPLACE  PROCEDURE JHS_Delete_UserDetail_V1(
P_UserID VARCHAR(100),
P_CreatedBy VARCHAR(100),
P_GrouploginID	VARCHAR(100), IN OUT cur REFCURSOR, IN OUT cur2 REFCURSOR, IN OUT cur3 REFCURSOR, IN OUT cur4 REFCURSOR, IN OUT cur5 REFCURSOR, IN OUT cur6 REFCURSOR, IN OUT cur7 REFCURSOR
)
AS $$

	DECLARE V_MobileNO	VARCHAR(50);
    V_UserName VARCHAR(45);
    V_UD_ID BIGINT;
    U_C_ID BIGINT;
    V_C_ID BIGINT;
    V_UserType BIGINT;
    V_RoleID VARCHAR(64);
    V_FDelete SMALLINT;
    V_CUserType BIGINT;
    G_UserName VARCHAR(256);
 V_GM_Uid VARCHAR(100);
    V_GSA_Id BIGINT;
v_handler_invoked TEXT;

BEGIN
    
    DECLARE CONTINUE HANDLER FOR NOT FOUND
	BEGIN
		v_handler_invoked := 1;
	END;
        
    DECLARE EXIT HANDLER FOR SQLEXCEPTION,SQLWARNING
	BEGIN
		GET DIAGNOSTICS CONDITION 1
		@Var_Msg = Message_TEXT;
		ROLLBACK;
		INSERT INTO ErrorMsg(StoredProcedureName,Error_Msg) VALUES('JHS_Delete_UserDetail_V1', @Var_Msg);
		SELECT '400' AS "HTTP Status", '400' AS "Code", 'User is not created, please try again after sometime' AS "Status";
	END; 

	SELECT UD_ID,RMN, UserName,C_ID,UserType  INTO V_UD_ID ,V_MobileNO ,V_UserName ,U_C_ID,V_UserType FROM UserDetail WHERE UserId = P_UserID LIMIT 1;
    
    SELECT  C_ID,RoleID,UserType INTO V_C_ID,V_RoleID,V_CUserType  FROM UserDetail WHERe UserID =P_CreatedBy;
    
    IF(COALESCE(P_GrouploginID,'')<>'')THEN
	BEGIN				
		SELECT UserName INTO G_UserName FROM UserDetail WHERE UserType =13 AND  UserID = P_GrouploginID LIMIT 1;
		SELECT GM_Uid INTO V_GM_Uid FROM GroupAdminDetail WHERE GA_Name = G_UserName LIMIT 1;
		SELECT GSA_Id INTO V_GSA_Id FROM  GroupSiteAdminMap WHERE  GM_Uid = V_GM_Uid AND C_ID = V_C_ID LIMIT 1;
	END ;
	END IF;
    
	
	IF (COALESCE(V_UD_ID,'')='') THEN
	BEGIN		
		OPEN cur FOR SELECT '300' AS 'HTTP Status', 'OK' AS 'Code', 'User does not exist' AS 'Message', 'Warning' AS 'Status','' AS 'UserImagePath';
	END;
	ELSE IF(V_C_ID = U_C_ID)THEN
	BEGIN
    
		IF(V_UserType  <> 2)THEN
        BEGIN       
		 IF(COALESCE(P_GrouploginID,'')= '' OR V_CUserType = 2 )THEN
		 BEGIN
			IF(COALESCE(P_GrouploginID,'')= '' OR  (COALESCE(V_GSA_Id,0)<> 0) )THEN
			BEGIN 	
				SELECT COALESCE(FDelete,0) INTO V_FDelete FROM UserFeatureAccessRights where ModuleID = '74E67AAF-CF8B-442D-B519-53ABCBA16691' AND FeatureID = '29120b0c-4097-4c4f-a6ba-6305694171b1' AND RoleID = V_RoleID LIMIT 1;
				
                IF((V_CUserType <> 2 AND V_FDelete = 1) OR V_CUserType = 2) THEN
				BEGIN
					START TRANSACTION;
					INSERT INTO UserAsset_History(UAST_ID, AssetName, IMEI, PD_ID, C_ID, UserID)
					SELECT UAST_ID, AssetName, IMEI, PD_ID, C_ID, UserID FROM UserAsset 
					WHERE UserID = P_UserID ;					
					
					SQL_SAFE_UPDATES := 0;
					DELETE FROM UserAsset WHERE UserID = P_UserID;
				
					INSERT INTO UserDetail_History(UD_ID, UserId, UserName, Created, UserPassword, ApiPassword, IsDefaultPasswordChanged, 
					IsApproved, IsLockedOut, LastLogin, LastPasswordChange, LastLockout, FailedPasswordAttemptCount, Descr, UserType, 
					UserStatus, LastUpdated, IsLoggedIn, DisplayName, RegisteredSource, MailID, RMN, C_ID, DefaultMapType, DefaultMap, 
					CreatedBy, RoleID, IOT_UserID, UserImagePath,HasBranch,Passcode, Enabletripmonitoring, OTPLoginCount, OTPLginTime, AppType, AccessStatus, 
					FcmID, Make, DType, Version,OTPEntryTime, SuperID, Sub_SuperID_1, IsDefaultPasscodeChanged, Region, UserTag)
					SELECT UD_ID, UserId, UserName, Created, UserPassword, ApiPassword, IsDefaultPasswordChanged, 
					IsApproved, IsLockedOut, LastLogin, LastPasswordChange, LastLockout, FailedPasswordAttemptCount, Descr, UserType, 
					UserStatus, LastUpdated, IsLoggedIn, DisplayName, RegisteredSource, MailID, RMN, C_ID, DefaultMapType, DefaultMap, 
					CreatedBy, RoleID, IOT_UserID, UserImagePath,HasBranch,Passcode, Enabletripmonitoring, OTPLoginCount, OTPLginTime, AppType, AccessStatus, 
					FcmID, Make, DType, Version,OTPEntryTime, SuperID, Sub_SuperID_1, IsDefaultPasscodeChanged, Region, UserTag
					FROM UserDetail 
					WHERE UD_ID = V_UD_ID LIMIT 1;
					
					
					INSERT INTO AuditUserLog(UserName,Actions,CreatedBy,GrouploginID)
					VALUES(V_UserName,'Deleted',P_CreatedBy,P_GrouploginID);
					
					SQL_SAFE_UPDATES := 0;



                    DELETE FROM UserBranchMapping WHERE UserID = P_UserID;
                    DELETE FROM DeviceUserMap where UserID  = P_UserID;
                    DELETE FROM ClientGSTINDetail WHERE CreatedBy = P_UserID;
                    DELETE FROM UserElockEnable WHERE UserID  = P_UserID;
                    DELETE FROM OTPAuth WHERE UserName = V_UserName;
                    DELETE FROM OTPAuth WHERE RMN = V_MobileNO;
                    DELETE FROM UserAsset WHERE UserID = P_UserID;
                    DELETE FROM UserDetail WHERE UD_ID = V_UD_ID;
					
					SQL_SAFE_UPDATES := 0;
					UPDATE Onboardprofile
					SET Userprofile = 0
					WHERE MobileNo = V_MobileNO; 
					
					OPEN cur2 FOR SELECT '200' AS 'HTTP Status', 'OK' AS 'Code', 'User has been removed successfully' AS 'Message','Success' AS 'Status',
					UserImagePath FROM UserDetail_History WHERE UserID = P_UserID;
        
					COMMIT;
				END;
				ELSE
				BEGIN
						OPEN cur3 FOR SELECT '300' AS 'HTTP Status', 'User does not have permission to delete user' AS 'Message';
				END;
				END IF;
            END ;
            ELSE
            BEGIN
					OPEN cur4 FOR SELECT '300' AS 'HTTP Status', 'User not mapped to group admin' AS 'Message';
            END ;
            END IF ;
         END ;
         ELSE 
         BEGIN
			OPEN cur5 FOR SELECT '300' AS 'HTTP Status', 'Invalid user' AS 'Message';
         END ;
         END IF;
        END;
        ELSE 
        BEGIN
			OPEN cur6 FOR SELECT '300' AS 'HTTP Status', 'SiteAdmin cannot delete' AS 'Message';
        END ;
        END IF ;
                    
	END;
    ELSE 
    BEGIN 
		OPEN cur7 FOR SELECT '300' AS 'HTTP Status', 'Invalid loginid or userid not under this loginid' AS 'Message';
    END ;
    END IF ;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- SQLINES FOR EVALUATION USE ONLY (14 DAYS)
CREATE OR REPLACE  PROCEDURE JHS_Get_UserDetail_V3(  
	P_Userid 	VARCHAR(50),  
	P_CreatedBy VARCHAR(100),  
	P_UserType 	INT,
	P_PageSize    INT,
	P_PageIndex   INT,
    P_SearchName	VARCHAR(100), IN OUT cur REFCURSOR, IN OUT cur2 REFCURSOR, IN OUT cur3 REFCURSOR, IN OUT cur4 REFCURSOR, IN OUT cur5 REFCURSOR, IN OUT cur6 REFCURSOR, IN OUT cur7 REFCURSOR, IN OUT cur8 REFCURSOR, IN OUT cur9 REFCURSOR, IN OUT cur10 REFCURSOR, IN OUT cur11 REFCURSOR
 )
AS $$

	DECLARE V_Defaultmaptype INT;  
 V_Defaultmap INT;
 V_C_ID BIGINT;
    Page_Index INT; 
    V_RoleID VARCHAR(64);
v_handler_invoked TEXT;

BEGIN 
    
	DECLARE CONTINUE HANDLER FOR NOT FOUND
    BEGIN
		v_handler_invoked := 1;
    END;
	
    DECLARE EXIT HANDLER FOR SQLEXCEPTION, SQLWARNING
	BEGIN
		GET DIAGNOSTICS CONDITION 1
		@p = Message_TEXT;
		INSERT INTO ErrorMsg(StoredProcedureName, Error_Msg) VALUES('JHS_Get_UserDetail_V3', @p);
        
	END;
    
	P_PageIndex := P_PageIndex-1;    
	Page_Index:=P_PageSize*P_PageIndex;
    
	IF(P_Userid IS NULL) THEN
	BEGIN  
		SELECT C_ID, UserType, RoleID INTO V_C_ID, P_UserType, V_RoleID FROM UserDetail WHERE UserId = P_CreatedBy;

		IF(P_UserType = 2) THEN
		BEGIN
			OPEN cur FOR SELECT * FROM (
			SELECT A.UD_ID, A.UserId, A.UserName, A.Created, '' AS UserPassword, '' AS ApiPassword, A.IsDefaultPasswordChanged, 
            A.IsApproved, A.IsLockedOut, A.LastLogin, A.LastPasswordChange, A.LastLockout, A.FailedPasswordAttemptCount, 
            A.Descr, A.UserType, A.UserStatus, A.LastUpdated, A.IsLoggedIn, A.DisplayName, A.RegisteredSource, A.MailID, 
            A.RMN AS MobileNO, A.C_ID, A.DefaultMapType, L.M_ID AS Defaultmap, L.LocationName AS LocationName, A.CreatedBy, 
            R.RoleName, A.RoleID, A.IOT_UserID, A.SuperID, A.UserImagePath,
            CASE WHEN A.HasBranch=0 THEN 'False' ELSE 'True' END AS HasBranch,M.BranchIDs,'' AS Passcode,U.UserName AS superUserName,A.UserTag,COALESCE(UE.Elock_access_level, 0) AS Elock_access_level
			FROM UserDetail A   
            LEFT JOIN (SELECT UserID,COALESCE(GROUP_CONCAT(BranchID),'')AS BranchIDs 
            FROM UserBranchMapping GROUP BY UserID) M ON M.UserID=A.UserID
			INNER JOIN MapLocations L ON L.M_ID = COALESCE(A.DefaultMap,1)   
			LEFT JOIN Roles R ON A.RoleID = R.RoleID
            LEFT JOIN UserDetail U ON U.UserId = A.SuperID
            LEFT JOIN UserElockEnable UE ON A.UserId=UE.UserId
			WHERE A.UserType = 3 AND A.UserStatus = 'A' AND A.C_ID = V_C_ID	AND COALESCE(A.DefaultMapType,1) = 1
            AND (A.DisplayName LIKE COALESCE(CONCAT('%', P_SearchName, '%'),A.DisplayName) OR A.RMN LIKE COALESCE(CONCAT('%', P_SearchName, '%'),A.RMN))
			UNION  
			SELECT B.UD_ID, B.UserId, B.UserName, B.Created, '' AS UserPassword, '' AS ApiPassword, B.IsDefaultPasswordChanged, 
            B.IsApproved, B.IsLockedOut, B.LastLogin, B.LastPasswordChange, B.LastLockout, B.FailedPasswordAttemptCount, 
            B.Descr, B.UserType, B.UserStatus, B.LastUpdated, B.IsLoggedIn, B.DisplayName, B.RegisteredSource, B.MailID, 
            B.RMN AS MobileNO, B.C_ID, B.DefaultMapType,L.GeofenceID AS Defaultmap, L.GeofenceName AS LocationName, B.CreatedBy, 
            R.RoleName, B.RoleID, B.IOT_UserID, B.SuperID ,B.UserImagePath,
            CASE WHEN B.HasBranch=0 THEN 'False' ELSE 'True' END AS HasBranch,M.BranchIDs,'' AS Passcode,U.UserName AS superUserName,B.UserTag,COALESCE(UE.Elock_access_level, 0) AS Elock_access_level
			FROM UserDetail B
            LEFT JOIN(SELECT UserID,COALESCE(GROUP_CONCAT(BranchID),'')AS BranchIDs 
            FROM UserBranchMapping GROUP BY UserID)M ON M.UserID=B.UserID
			LEFT JOIN GeofenceMaster L ON L.GeofenceID = B.DefaultMap  
			LEFT JOIN Roles R ON B.RoleID = R.RoleID
			LEFT JOIN UserDetail U ON U.UserId = B.SuperID
            LEFT JOIN UserElockEnable UE ON B.UserId=UE.UserId
			WHERE B.UserType = 3 AND B.C_ID = V_C_ID AND B.DefaultMapType = 2 
            AND (B.DisplayName LIKE COALESCE(CONCAT('%', P_SearchName, '%'),B.DisplayName) OR B.RMN LIKE COALESCE(CONCAT('%', P_SearchName, '%'),B.RMN)))C
            ORDER BY DisplayName
			LIMIT P_PageSize OFFSET Page_Index;
	
			OPEN cur2 FOR SELECT COUNT(*) AS TotalRecords,P_PageIndex+1 AS PageIndex,P_PageSize AS PageSize,CEILING(COUNT(*)/P_PageSize) AS TotalPages
			FROM (
				SELECT A.UD_ID
				FROM UserDetail A   
				LEFT JOIN (SELECT UserID,COALESCE(GROUP_CONCAT(BranchID),'')AS BranchIDs 
				FROM UserBranchMapping GROUP BY UserID) M ON M.UserID=A.UserID
				INNER JOIN MapLocations L ON L.M_ID = COALESCE(A.DefaultMap,1)   
				LEFT JOIN Roles R ON A.RoleID = R.RoleID
				LEFT JOIN UserDetail U ON U.UserId = A.SuperID
				WHERE A.UserType = 3 AND A.UserStatus = 'A' AND A.C_ID = V_C_ID	AND COALESCE(A.DefaultMapType,1) = 1
				AND (A.DisplayName LIKE COALESCE(CONCAT('%', P_SearchName, '%'),A.DisplayName) OR A.RMN LIKE COALESCE(CONCAT('%', P_SearchName, '%'),A.RMN))
				UNION  
				SELECT B.UD_ID
				FROM UserDetail B
				LEFT JOIN(SELECT UserID,COALESCE(GROUP_CONCAT(BranchID),'')AS BranchIDs 
				FROM UserBranchMapping GROUP BY UserID)M ON M.UserID=B.UserID
				LEFT JOIN GeofenceMaster L ON L.GeofenceID = B.DefaultMap  
				LEFT JOIN Roles R ON B.RoleID = R.RoleID
				LEFT JOIN UserDetail U ON U.UserId = B.SuperID
				WHERE B.UserType = 3 AND B.C_ID = V_C_ID AND B.DefaultMapType = 2 
				AND (B.DisplayName LIKE COALESCE(CONCAT('%', P_SearchName, '%'),B.DisplayName) OR B.RMN LIKE COALESCE(CONCAT('%', P_SearchName, '%'),B.RMN))
			)L;
			
		END;
		ELSE IF(P_UserType = 3) THEN
		BEGIN
             
			DROP TEMPORARY TABLE IF EXISTS TempUserV31; 
			CREATE TEMPORARY TABLE TempUserV31
			OPEN cur3 FOR SELECT * FROM (
			SELECT A.UD_ID, A.UserId, A.UserName, A.Created, '' AS UserPassword, '' AS ApiPassword, A.IsDefaultPasswordChanged, 
            A.IsApproved, A.IsLockedOut, A.LastLogin, A.LastPasswordChange, A.LastLockout, A.FailedPasswordAttemptCount, 
            A.Descr, A.UserType, A.UserStatus, A.LastUpdated, A.IsLoggedIn, A.DisplayName, A.RegisteredSource, A.MailID, 
            A.RMN AS MobileNO, A.C_ID, A.DefaultMapType, L.M_ID AS Defaultmap, L.LocationName AS LocationName, A.CreatedBy, 
            R.RoleName, A.RoleID, A.IOT_UserID, A.SuperID ,A.UserImagePath,
            CASE WHEN A.HasBranch=0 THEN 'False' ELSE 'True' END AS HasBranch,M.BranchIDs,'' AS Passcode,U.UserName AS superUserName,A.UserTag,COALESCE(UE.Elock_access_level, 0) AS Elock_access_level
			FROM UserDetail A   
            LEFT JOIN(SELECT UserID,COALESCE(GROUP_CONCAT(BranchID),'')AS BranchIDs 
            FROM UserBranchMapping GROUP BY UserID) M ON M.UserID=A.UserID
			INNER JOIN MapLocations L ON L.M_ID = COALESCE(A.DefaultMap,1)   
			LEFT JOIN Roles R ON A.RoleID = R.RoleID
            LEFT JOIN UserDetail U ON U.UserId = A.SuperID
            LEFT JOIN UserElockEnable UE  ON A.UserId=UE.UserId
			WHERE A.UserType = P_UserType AND A.UserStatus = 'A' AND A.C_ID = V_C_ID AND A.CreatedBy = P_CreatedBy
            AND COALESCE(A.DefaultMapType,1) = 1 AND (A.DisplayName LIKE COALESCE(CONCAT('%', P_SearchName, '%'),A.DisplayName) OR A.RMN LIKE COALESCE(CONCAT('%', P_SearchName, '%'),A.RMN))
			UNION  
			SELECT B.UD_ID, B.UserId, B.UserName, B.Created, '' AS UserPassword, '' AS ApiPassword, B.IsDefaultPasswordChanged, 
            B.IsApproved, B.IsLockedOut, B.LastLogin, B.LastPasswordChange, B.LastLockout, B.FailedPasswordAttemptCount, 
            B.Descr, B.UserType, B.UserStatus, B.LastUpdated, B.IsLoggedIn, B.DisplayName, B.RegisteredSource, B.MailID, 
            B.RMN AS MobileNO, B.C_ID, B.DefaultMapType, L.GeofenceID AS Defaultmap, L.GeofenceName AS LocationName, B.CreatedBy, 
            R.RoleName, B.RoleID, B.IOT_UserID, B.SuperID ,B.UserImagePath,
            CASE WHEN B.HasBranch=0 THEN 'False' ELSE 'True' END AS HasBranch,M.BranchIDs,'' AS Passcode,U.UserName AS superUserName,B.UserTag,COALESCE(UE.Elock_access_level, 0) AS Elock_access_level
			FROM UserDetail B   
            LEFT JOIN (SELECT UserID,COALESCE(GROUP_CONCAT(BranchID),'')AS BranchIDs 
            FROM UserBranchMapping GROUP BY UserID) M ON M.UserID=B.UserID
			LEFT JOIN GeofenceMaster L ON L.GeofenceID = B.DefaultMap  
			LEFT JOIN Roles R ON B.RoleID = R.RoleID  
            LEFT JOIN UserDetail U ON U.UserId = B.SuperID
            LEFT JOIN UserElockEnable UE  ON B.UserId=UE.UserId
			WHERE B.UserType = P_UserType AND B.C_ID = V_C_ID AND B.DefaultMapType = 2 AND B.CreatedBy = P_CreatedBy
            AND (B.DisplayName LIKE COALESCE(CONCAT('%', P_SearchName, '%'),B.DisplayName) OR B.RMN LIKE COALESCE(CONCAT('%', P_SearchName, '%'),B.RMN))
			)A ORDER BY DisplayName;
            
            OPEN cur4 FOR SELECT * FROM TempUserV31
			LIMIT P_PageSize OFFSET Page_Index;
	
			OPEN cur5 FOR SELECT COUNT(*) AS TotalRecords,P_PageIndex+1 AS PageIndex,P_PageSize AS PageSize,CEILING(COUNT(*)/P_PageSize) AS TotalPages
			FROM TempUserV31;
             
		END;
		END IF;
        END IF;
	END;
	ELSE  
	BEGIN  
		IF(P_UserType = 3) THEN
		BEGIN  		  
			SELECT Defaultmaptype, DefaultMap INTO V_Defaultmaptype, V_Defaultmap FROM UserDetail  
			WHERE UserId = P_Userid;		 
		END;  
		ELSE IF(P_UserType=2) THEN
		BEGIN  
			SELECT Defaultmaptype, DefaultMap INTO V_Defaultmaptype, V_Defaultmap FROM ClientDetail  
			WHERE C_ID IN (Select C_ID from UserDetail WHERE UserId = P_Userid);  
		END;  
        END IF;
        END IF;
        
		IF(V_Defaultmaptype = 1) THEN
		BEGIN
			DROP TEMPORARY TABLE IF EXISTS TempUserV32; 
			CREATE TEMPORARY TABLE TempUserV32
			OPEN cur6 FOR SELECT A.UD_ID, A.UserId, A.UserName, A.Created, '' AS UserPassword, '' AS ApiPassword, A.IsDefaultPasswordChanged, 
            A.IsApproved, A.IsLockedOut, A.LastLogin, A.LastPasswordChange, A.LastLockout, A.FailedPasswordAttemptCount, 
            A.Descr, UserType, UserStatus, A.LastUpdated, A.IsLoggedIn, A.DisplayName, A.RegisteredSource, A.MailID, 
            A.RMN AS MobileNO, A.C_ID, A.DefaultMapType,L.M_ID AS Defaultmap,L.LocationName AS LocationName, A.CreatedBy, 
            R.RoleName, A.RoleID, A.IOT_UserID, A.SuperID, A.UserImagePath ,
            CASE WHEN A.HasBranch=0 THEN 'False' ELSE 'True' END AS HasBranch,M.BranchIDs,'' AS Passcode,A.UserTag,COALESCE(UE.Elock_access_level, 0) AS Elock_access_level
			FROM UserDetail A   
            LEFT JOIN (SELECT UserID,COALESCE(GROUP_CONCAT(BranchID),'')AS BranchIDs 
            FROM UserBranchMapping GROUP BY UserID) M ON M.UserID=A.UserID
			INNER JOIN MapLocations L ON L.M_ID = V_Defaultmap
			LEFT JOIN Roles R ON A.RoleID = R.RoleID 
            LEFT JOIN UserElockEnable UE  ON A.UserId=UE.UserId
			WHERE A.UserId = P_Userid AND A.UserType = P_UserType
            AND (A.DisplayName LIKE COALESCE(CONCAT('%', P_SearchName, '%'),A.DisplayName) OR A.RMN LIKE COALESCE(CONCAT('%', P_SearchName, '%'),A.RMN));	
            
            OPEN cur7 FOR SELECT * FROM TempUserV32
			LIMIT P_PageSize OFFSET Page_Index;
	
			OPEN cur8 FOR SELECT COUNT(*) AS TotalRecords,P_PageIndex+1 AS PageIndex,P_PageSize AS PageSize,CEILING(COUNT(*)/P_PageSize) AS TotalPages
			FROM TempUserV32;
		END;
		ELSE IF(V_Defaultmaptype = 2) THEN
		BEGIN 
			DROP TEMPORARY TABLE IF EXISTS TempUserV33; 
			CREATE TEMPORARY TABLE TempUserV33
            
			OPEN cur9 FOR SELECT A.UD_ID, A.UserId, A.UserName, A.Created, '' AS UserPassword, '' AS ApiPassword, A.IsDefaultPasswordChanged, 
            A.IsApproved, A.IsLockedOut, A.LastLogin, A.LastPasswordChange, A.LastLockout, A.FailedPasswordAttemptCount, 
            A.Descr, UserType, UserStatus, A.LastUpdated, A.IsLoggedIn, A.DisplayName, A.RegisteredSource, A.MailID, 
            A.RMN AS MobileNO, A.C_ID, A.DefaultMapType, L.GeofenceID AS Defaultmap,L.GeofenceName AS LocationName, 
            A.CreatedBy , R.RoleName, A.RoleID, A.IOT_UserID, A.SuperID , A.UserImagePath ,
            CASE WHEN A.HasBranch=0 THEN 'False' ELSE 'True' END AS HasBranch,M.BranchIDs,'' AS Passcode,A.UserTag,COALESCE(UE.Elock_access_level, 0) AS Elock_access_level
			FROM UserDetail A   
            LEFT JOIN (SELECT UserID,COALESCE(GROUP_CONCAT(BranchID),'')AS BranchIDs 
            FROM UserBranchMapping GROUP BY UserID) M ON M.UserID=A.UserID
			Left JOIN GeofenceMaster L ON L.GeofenceID = V_Defaultmap
			LEFT JOIN Roles R ON A.RoleID = R.RoleID 
            LEFT JOIN UserElockEnable UE ON A.UserId=UE.UserId
			WHERE A.UserId = P_Userid AND A.UserType = P_UserType
            AND (A.DisplayName LIKE COALESCE(CONCAT('%', P_SearchName, '%'),A.DisplayName) OR A.RMN LIKE COALESCE(CONCAT('%', P_SearchName, '%'),A.RMN));
            
            OPEN cur10 FOR SELECT * FROM TempUserV33
			LIMIT P_PageSize OFFSET Page_Index;
	
			OPEN cur11 FOR SELECT COUNT(*) AS TotalRecords,P_PageIndex+1 AS PageIndex,P_PageSize AS PageSize,CEILING(COUNT(*)/P_PageSize) AS TotalPages
			FROM TempUserV33;
		END;
        END IF;
        END IF;
	 END;
     END IF;
END;
$$ LANGUAGE plpgsql;

-- SQLINES FOR EVALUATION USE ONLY (14 DAYS)
CREATE OR REPLACE  PROCEDURE JHS_Insert_UserDetail_V2(  
	P_UserID					VARCHAR(100),
	P_UserName					VARCHAR(256),
	P_UserPassword				VARCHAR(256),
	P_Apipassword				VARCHAR(256),
	P_IsDefaultPasswordChanged	BOOLEAN,
	P_IsApproved				BOOLEAN,
	P_IsLockedOut				BOOLEAN,
	P_LastLogin					TIMESTAMP(3),
	P_Descr						VARCHAR(8000),
	P_UserType					INT,
	P_IsLoggedIn				BOOLEAN,
	P_DisplayName				VARCHAR(100),
	P_RegisteredSource			VARCHAR(100),
	P_C_ID						BIGINT,
	P_MailID					VARCHAR(100),
	P_MobileNO					VARCHAR(100),
	P_SaveMode					VARCHAR(50),
	P_DefaultMapType			SMALLINT,
	P_DefaultMap				INT,
	P_CreatedBy					VARCHAR(100),
	P_RoleID					VARCHAR(100),
	P_IOT_UserID				BIGINT,
	P_SuperID					VARCHAR(100),
    P_UserImagePath             VARCHAR(300),
    P_HasBranch					INT,
    P_BranchIDs					JSON,
    P_Passcode                  VARCHAR(100),
    P_UserTag					JSON,
    P_Elock_access_level        SMALLINT,
    P_GrouploginID				VARCHAR(100), IN OUT cur REFCURSOR, IN OUT cur2 REFCURSOR, IN OUT cur3 REFCURSOR, IN OUT cur4 REFCURSOR, IN OUT cur5 REFCURSOR, IN OUT cur6 REFCURSOR, IN OUT cur7 REFCURSOR, IN OUT cur8 REFCURSOR, IN OUT cur9 REFCURSOR, IN OUT cur10 REFCURSOR, IN OUT cur11 REFCURSOR, IN OUT cur12 REFCURSOR, IN OUT cur13 REFCURSOR, IN OUT cur14 REFCURSOR, IN OUT cur15 REFCURSOR
)
AS $$

	DECLARE V_UserID VARCHAR(100);
    V_RoleType INT;
    V_ProfileID INT;
 V_ProfileID2 INT;
    V_RoleID VARCHAR(100);
    V_RoleName VARCHAR(100);
    V_RMN VARCHAR(100);
    C_D_ID INT ;
    C_UD_ID BIGINT ;
    C_OBP_ID BIGINT;
    V_UD_ID BIGINT;
    V_FCreate SMALLINT;
    V_FUpdate SMALLINT;
    V_UserType BIGINT;
    V_UE_ID BIGINT;
    V_Elock_access_level SMALLINT;
 G_UserName VARCHAR(256);
 V_GM_Uid VARCHAR(100);
    V_GSA_Id BIGINT;
v_handler_invoked TEXT;

BEGIN
    
    DECLARE CONTINUE HANDLER FOR NOT FOUND
    BEGIN
	v_handler_invoked := 1;
    END;
    
	DECLARE EXIT HANDLER FOR SQLEXCEPTION, SQLWARNING
	BEGIN
		GET DIAGNOSTICS CONDITION 1
		@p2 = Message_TEXT;
        ROLLBACK;
		INSERT INTO ErrorMsg(StoredProcedureName, Error_Msg) VALUES('JHS_Insert_UserDetail_V2', @p2);
        SELECT '' AS username, '' AS userpassword, '400' AS Sts, 'User not created, please try again after sometime' AS Msg;
	END;
    
			SELECT D_ID INTO C_D_ID FROM Driver WHERE MobileNumber = P_MobileNO limit 1;
			SELECT UD_ID  INTO C_UD_ID FROM UserDetail  WHERE UserName = P_UserName OR RMN = P_MobileNO limit 1;
			SELECT OBP_ID INTO C_OBP_ID FROM Onboardprofile WHERE MobileNo = P_MobileNO LIMIT 1;
            SELECT UserType,RoleID INTO V_UserType,V_RoleID FROM UserDetail WHERE UserID = P_CreatedBy LIMIT 1;
			SELECT RoleTypeID,RoleName INTO V_RoleType,V_RoleName FROM Roles WHERE RoleID =  P_RoleID AND  C_ID = P_C_ID LIMIT 1;
            V_ProfileID := CASE WHEN V_RoleType = 1 THEN 4 END;
            IF(COALESCE(P_GrouploginID,'')<>'')THEN
			BEGIN				
				SELECT UserName INTO G_UserName FROM UserDetail WHERE UserType =13 AND  UserID = P_GrouploginID LIMIT 1;
				SELECT GM_Uid INTO V_GM_Uid FROM GroupAdminDetail WHERE GA_Name = G_UserName LIMIT 1;
				SELECT GSA_Id INTO V_GSA_Id FROM  GroupSiteAdminMap WHERE  GM_Uid = V_GM_Uid AND C_ID = P_C_ID LIMIT 1;
			END ;
			END IF;
                       
	IF(COALESCE(P_DefaultMapType,'') = '' OR COALESCE(P_DefaultMap,'') = '') THEN
	BEGIN
		P_DefaultMap := 1;
        P_DefaultMapType := 1;
	END;
	END IF;
		IF(COALESCE(V_RoleName,'')<>'')THEN
        BEGIN
		SELECT COALESCE(FCreate,0),COALESCE(FUpdate,0) INTO V_FCreate,V_FUpdate FROM UserFeatureAccessRights where ModuleID = '74E67AAF-CF8B-442D-B519-53ABCBA16691' AND FeatureID = '29120b0c-4097-4c4f-a6ba-6305694171b1' AND RoleID = V_RoleID LIMIT 1;
			IF(COALESCE(P_GrouploginID,'')= '' OR (COALESCE(V_GSA_Id,0)<> 0) )THEN
			BEGIN
				IF(COALESCE(P_GrouploginID,'')= '' OR V_UserType = 2)THEN
				BEGIN      
						IF(LOWER(P_SaveMode) = 'create') THEN
						BEGIN
							IF((V_FCreate = 1 AND V_UserType <>2) OR V_UserType = 2) THEN
							BEGIN
										
											IF (COALESCE(C_D_ID,'')='') then
											BEGIN
												IF(COALESCE(C_UD_ID,'')='')  THEN		
												BEGIN
													START TRANSACTION;
													P_UserID := UUID();
			
													INSERT INTO UserDetail(UserId, UserName, UserPassword, ApiPassword, IsDefaultPasswordChanged, IsApproved, 
													IsLockedOut, LastLogin, Descr, UserType, IsLoggedIn, DisplayName, RegisteredSource, C_ID, MailID, 
													RMN, DefaultMapType, DefaultMap, CreatedBy ,RoleID, IOT_UserID, 
													SuperID ,UserImagePath,HasBranch,Passcode,AppType,UserTag)
													VALUES(P_UserID, P_UserName, P_UserPassword, P_ApiPassword, 0, 1, 
													P_IsLockedOut, P_LastLogin, P_Descr, P_UserType, P_IsLoggedIn, P_DisplayName,P_RegisteredSource, P_C_ID, P_MailID, 
													P_MobileNO, P_DefaultMapType, P_DefaultMap, P_CreatedBy, P_RoleID,
													P_IOT_UserID, P_SuperID, P_UserImagePath,P_HasBranch,P_Passcode,1,P_UserTag);
													
													INSERT INTO UserElockEnable (C_ID, UserId, CreatedBy, CreatedDate, LastUpdatedDate, Elock_access_level)
													VALUES (P_C_ID, P_UserID, P_CreatedBy, NOW(), NOW(), P_Elock_access_level);
				
													INSERT INTO AuditUserLog(UserName,Actions,CreatedBy,GrouploginID) 
													VALUES(P_UserName, 'Inserted',P_CreatedBy,P_GrouploginID);
													
													IF (COALESCE(C_OBP_ID,'')='')THEN 
													BEGIN	
															IF (V_ProfileID = 4) THEN
															BEGIN													
																	INSERT INTO Onboardprofile(MobileNo,Userprofile,OnboardFrom,ProfileOBD,Prevprofile,Currprofile)
																	VALUES(P_MobileNO,V_ProfileID,1,'[4]',V_ProfileID,V_ProfileID);													
															END;
															END IF;
													END;
													ELSE IF (COALESCE(C_OBP_ID,'')<>'')THEN 
													BEGIN					
															SQL_SAFE_UPDATES := 0;
														
															UPDATE Onboardprofile
															SET Userprofile = V_ProfileID,
															Currprofile	=	V_ProfileID				
															WHERE OBP_ID = C_OBP_ID; 
													END;            
													END IF;
													END IF;
													
													COMMIT; 									
													OPEN cur FOR SELECT P_UserID AS UserID, '200' AS Sts, 'User has been created successfully' AS Msg,'0' Roleupdate,'' Roleid,
													'' Rolename;
												
												END;
												ELSE
												BEGIN
													OPEN cur2 FOR SELECT '' AS UserID, '201' AS Sts, 'User already exists with the given email or mobile number' AS Msg;
												END;
												END IF;
											END;
											ELSE
											BEGIN
												OPEN cur3 FOR SELECT '' AS UserID, '201' AS Sts, 'MobileNo already exits for driver' AS Msg;
											END;
											END IF;
										
							END;
							ELSE
							BEGIN
									OPEN cur4 FOR SELECT '' AS UserID, '201' AS Sts, 'User does not have permission to create user' AS Msg;
							END;
							END IF;
						END;
						ELSE IF(LOWER(P_SaveMode) = 'modify') THEN
						BEGIN
							IF((V_FUpdate = 1 AND V_UserType <> 2) OR V_UserType = 2)THEN	
							BEGIN
									SELECT USerID ,UD_ID, RMN,RoleID INTO V_UserID, V_UD_ID, V_RMN,V_RoleID FROM UserDetail WHERE UserId = P_UserID AND C_ID = P_C_ID LIMIT 1;
									SELECT UE_ID,Elock_access_level INTO V_UE_ID,V_Elock_access_level FROM UserElockEnable WHERE UserId = P_UserID  LIMIT 1;
											
									IF(IFnull(V_UD_ID,'')<>'')THEN
									BEGIN
											IF ((V_UserID = P_UserID) AND (V_RMN = P_MobileNO)) THEN
											BEGIN                
																			
												SQL_SAFE_UPDATES := 0;
												START TRANSACTION;
													UPDATE UserDetail
													SET UserName					= COALESCE(P_UserName, UserName),										
														IsApproved					= COALESCE(P_IsApproved,IsApproved),
														IsLockedOut					= COALESCE(P_IsLockedOut, IsLockedOut),
														LastLogin					= COALESCE(P_LastLogin,LastLogin), 
														Descr						= COALESCE(P_Descr, Descr),
														UserType					= COALESCE(P_UserType, UserType),
														IsLoggedIn					= COALESCE(P_IsLoggedIn, IsLoggedIn),
														DisplayName					= COALESCE(P_DisplayName, DisplayName),
														RegisteredSource			= COALESCE(P_RegisteredSource, RegisteredSource),
														MailID						= COALESCE(P_MailID,MailID),
													
														DefaultMap					= COALESCE(P_DefaultMap, DefaultMap),
														DefaultMapType				= COALESCE(P_DefaultMapType, DefaultMapType),
														ModifiedBy					= COALESCE(P_CreatedBy, CreatedBy),
														LastUpdated					= NOW(3),
														RoleID                      = COALESCE(P_RoleID, RoleID),
														SuperID                     = COALESCE(P_SuperID, SuperID),
														UserImagePath               = P_UserImagePath,
														HasBranch					= COALESCE(P_HasBranch,HasBranch),
														Passcode					= COALESCE(P_Passcode,Passcode),
														UserTag						= P_UserTag
													WHERE UD_ID = V_UD_ID;
													
													
													
												IF P_Elock_access_level = 0 THEN
												BEGIN
													DELETE FROM UserElockEnable WHERE UE_ID = V_UE_ID;
												END;
												ELSE
												BEGIN
													
														IF (COALESCE(V_UE_ID,'')<>'') THEN
														BEGIN
																IF (COALESCE(V_Elock_access_level,0) <> P_Elock_access_level) THEN
																BEGIN
																	UPDATE UserElockEnable 
																	SET Elock_access_level = P_Elock_access_level,
																		LastUpdatedDate = NOW()
																	WHERE UE_ID = V_UE_ID;
																END;    
																END IF;
														END;
														ELSE
														BEGIN
																INSERT INTO UserElockEnable (C_ID, UserId, CreatedBy, CreatedDate, LastUpdatedDate, Elock_access_level)
																VALUES (P_C_ID, P_UserID, P_CreatedBy, NOW(), NOW(), P_Elock_access_level);
														END;
														END IF;
												END;
												END IF;
												
													INSERT INTO AuditUserLog(UserName,Actions,CreatedBy,GrouploginID) 
													VALUES(P_UserName, 'Updated',P_CreatedBy,P_GrouploginID);
													
													
													
													IF(P_RoleID <> V_RoleID)THEN
													BEGIN
															IF (V_ProfileID = 4) THEN
															BEGIN
																	SQL_SAFE_UPDATES := 0;
																	
																	UPDATE Onboardprofile
																		SET ProfileOBD =  '[4]',
																		Userprofile = V_ProfileID,
																		Currprofile	=	V_ProfileID		
																	WHERE OBP_ID = C_OBP_ID; 
																	
															END;	
															END IF;
													END;
													END IF;
												COMMIT;   
												
												IF(P_RoleID <> V_RoleID)THEN
												BEGIN
													OPEN cur5 FOR SELECT P_UserID AS UserID, '200' Sts, 'User details are updated successfully' AS Msg,'1' Roleupdate,P_RoleID AS Roleid,
														V_RoleName AS Rolename;
												END;
												ELSE
												BEGIN
													OPEN cur6 FOR SELECT P_UserID AS UserID, '200' Sts, 'User details are updated successfully' AS Msg,'0' Roleupdate,'' Roleid,
													'' Rolename;
												END;
												END IF;
											END;
											ELSE IF (COALESCE(C_D_ID,'')='') then
											BEGIN 
													IF NOT EXISTS (SELECT 'X' FROM UserDetail WHERE RMN = P_MobileNO AND UserId <> P_UserID LIMIT 1)THEN
													BEGIN 
														
														SQL_SAFE_UPDATES := 0;
														START TRANSACTION;
															UPDATE UserDetail
															SET UserName					= COALESCE(P_UserName, UserName),											
																IsApproved					= COALESCE(P_IsApproved,IsApproved),
																IsLockedOut					= COALESCE(P_IsLockedOut, IsLockedOut),
																LastLogin					= COALESCE(P_LastLogin,LastLogin), 
																Descr						= COALESCE(P_Descr, Descr),
																UserType					= COALESCE(P_UserType, UserType),
																IsLoggedIn					= COALESCE(P_IsLoggedIn, IsLoggedIn),
																DisplayName					= COALESCE(P_DisplayName, DisplayName),
																RegisteredSource			= COALESCE(P_RegisteredSource, RegisteredSource),
																MailID						= COALESCE(P_MailID,MailID),
															
																DefaultMap					= COALESCE(P_DefaultMap, DefaultMap),
																DefaultMapType				= COALESCE(P_DefaultMapType, DefaultMapType),
																ModifiedBy					= COALESCE(P_CreatedBy, CreatedBy),
																LastUpdated					= NOW(3),
																RoleID                      = COALESCE(P_RoleID, RoleID),
																SuperID                     = COALESCE(P_SuperID, SuperID),
																UserImagePath               = P_UserImagePath,
																HasBranch					= COALESCE(P_HasBranch,HasBranch),
																Passcode					= COALESCE(P_Passcode,Passcode),
																UserTag						= P_UserTag
															WHERE UD_ID = V_UD_ID;
															
															INSERT INTO AuditUserLog(UserName,Actions,CreatedBy,GrouploginID) 
															VALUES(P_UserName, 'Updated',P_CreatedBy,P_GrouploginID);
																					
															SQL_SAFE_UPDATES := 0;
															UPDATE Onboardprofile
															SET Userprofile = NUll			
															WHERE MobileNo = V_RMN; 
															
															UPDATE OTPAuth SET RMN = P_MobileNO WHERE UserName = P_UserName;
																	
															IF (COALESCE(C_OBP_ID,'')<>'')THEN 
															BEGIN																					
																	SQL_SAFE_UPDATES := 0;
																	
																	UPDATE Onboardprofile
																	SET Userprofile = V_ProfileID			
																	WHERE OBP_ID = C_OBP_ID;															
															END;
															ELSE IF (COALESCE(C_OBP_ID,'')='')THEN 
															BEGIN	
																	IF (V_ProfileID = 4) THEN
																	BEGIN														
																			INSERT INTO Onboardprofile(MobileNo,Userprofile,OnboardFrom,ProfileOBD,Prevprofile,Currprofile)
																			VALUES(P_MobileNO,V_ProfileID,1,'[4]',V_ProfileID,V_ProfileID);														
																	END;
																	END IF;
															END;
															END IF;
															END IF;
															
															
															IF P_Elock_access_level = 0 THEN
															BEGIN
																DELETE FROM UserElockEnable WHERE UE_ID = V_UE_ID;
															END;
															ELSE
															BEGIN
																
																	IF (COALESCE(V_UE_ID,'')<>'') THEN
																	BEGIN
																			IF (COALESCE(V_Elock_access_level,0) <> P_Elock_access_level) THEN
																			BEGIN
																				UPDATE UserElockEnable 
																				SET Elock_access_level = P_Elock_access_level,
																					LastUpdatedDate = NOW()
																				WHERE UE_ID = V_UE_ID;
																			END;    
																			END IF;
																	END;
																	ELSE
																	BEGIN
																			INSERT INTO UserElockEnable (C_ID, UserId, CreatedBy, CreatedDate, LastUpdatedDate, Elock_access_level)
																			VALUES (P_C_ID, P_UserID, P_CreatedBy, NOW(), NOW(), P_Elock_access_level);
																	END;
																	END IF;
															END;
															END IF;
												
															IF(P_RoleID <> V_RoleID)THEN
															BEGIN
																	IF (V_ProfileID = 4) THEN
																	BEGIN
																			SQL_SAFE_UPDATES := 0;
																			
																			UPDATE Onboardprofile
																				SET ProfileOBD =  '[4]',
																				Userprofile = V_ProfileID,
																				Currprofile	=	V_ProfileID		
																			WHERE OBP_ID = C_OBP_ID;															
																	END;
																	END IF;																													
															END;
															END IF;
														COMMIT;   
														
														IF(P_RoleID <> V_RoleID)THEN
														BEGIN
															OPEN cur7 FOR SELECT P_UserID AS UserID, '200' Sts, 'User details are updated successfully' AS Msg,'1' Roleupdate,P_RoleID AS Roleid,
																V_RoleName AS Rolename;
														END;
														ELSE
														BEGIN
															OPEN cur8 FOR SELECT P_UserID AS UserID, '200' Sts, 'User details are updated successfully' AS Msg,'0' Roleupdate,'' Roleid,
															'' Rolename;
														END;
														END IF;
													END;
													ELSE
													BEGIN 
														OPEN cur9 FOR SELECT P_UserID AS UserID, '201' AS Sts, 'User already exists with the given MobileNo' AS Msg;
													END;
													END IF;
											END;
											ELSE
											BEGIN
												OPEN cur10 FOR SELECT '' AS UserID, '400' Sts, 'MobileNo already exits for driver' AS Msg,'0' Roleupdate,'' Roleid,
															'' Rolename;
											END;
											END IF;
											END IF; 
									END;
									ELSE 
									BEGIN
											OPEN cur11 FOR SELECT '400' Sts, 'Invalid UserID' AS Msg;
									END ;
									END IF;
							END;
							ELSE
							BEGIN
									OPEN cur12 FOR SELECT '400' Sts, 'User does not have update permission' AS Msg;
							END;
							END IF;
									
						END;
						END IF;
						END IF;
                END ;
                ELSE 
                BEGIN
					OPEN cur13 FOR SELECT '400' Sts, 'Invalid UserID' AS Msg;
                END ;
                END IF;
            END ;
			ELSE 
			BEGIN
				OPEN cur14 FOR SELECT '400' Sts, 'User not mapped to group admin' AS Msg;
			END ;
			END IF;    
        END ;
        ELSE 
        BEGIN	
				OPEN cur15 FOR SELECT '400' Sts, 'Invalid RoleID' AS Msg;
        END ;
        END IF ;
END;
$$ LANGUAGE plpgsql;