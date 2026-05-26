/* @SQLines(Filename - tmpktq7_tt7.sql:1, type - procedures) */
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
            IF(IFNULL(P_GrouploginID,'')<>'')THEN
			BEGIN				
				SELECT UserName INTO G_UserName FROM UserDetail WHERE UserType =13 AND  UserID = P_GrouploginID LIMIT 1;
				SELECT GM_Uid INTO V_GM_Uid FROM GroupAdminDetail WHERE GA_Name = G_UserName LIMIT 1;
				SELECT GSA_Id INTO V_GSA_Id FROM  GroupSiteAdminMap WHERE  GM_Uid = V_GM_Uid AND C_ID = P_C_ID LIMIT 1;
			END ;
			END IF;
                       
	IF(IFNULL(P_DefaultMapType,'') = '' OR IFNULL(P_DefaultMap,'') = '') THEN
	BEGIN
		P_DefaultMap := 1;
        P_DefaultMapType := 1;
	END;
	END IF;
		IF(IFNULL(V_RoleName,'')<>'')THEN
        BEGIN
		SELECT IFNULL(FCreate,0),IFNULL(FUpdate,0) INTO V_FCreate,V_FUpdate FROM UserFeatureAccessRights where ModuleID = '74E67AAF-CF8B-442D-B519-53ABCBA16691' AND FeatureID = '29120b0c-4097-4c4f-a6ba-6305694171b1' AND RoleID = V_RoleID LIMIT 1;
			IF(IFNULL(P_GrouploginID,'')= '' OR (IFNULL(V_GSA_Id,0)<> 0) )THEN
			BEGIN
				IF(IFNULL(P_GrouploginID,'')= '' OR V_UserType = 2)THEN
				BEGIN      
						IF(LOWER(P_SaveMode) = 'create') THEN
						BEGIN
							IF((V_FCreate = 1 AND V_UserType <>2) OR V_UserType = 2) THEN
							BEGIN
										
											IF (IFNULL(C_D_ID,'')='') then
											BEGIN
												IF(IFNULL(C_UD_ID,'')='')  THEN		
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
													
													IF (IFNULL(C_OBP_ID,'')='')THEN 
													BEGIN	
															IF (V_ProfileID = 4) THEN
															BEGIN													
																	INSERT INTO Onboardprofile(MobileNo,Userprofile,OnboardFrom,ProfileOBD,Prevprofile,Currprofile)
																	VALUES(P_MobileNO,V_ProfileID,1,'[4]',V_ProfileID,V_ProfileID);													
															END;
															END IF;
													END;
													ELSE IF (IFNULL(C_OBP_ID,'')<>'')THEN 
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
													SET UserName					= IFNULL(P_UserName, UserName),										
														IsApproved					= IFNULL(P_IsApproved,IsApproved),
														IsLockedOut					= IFNULL(P_IsLockedOut, IsLockedOut),
														LastLogin					= IFNULL(P_LastLogin,LastLogin), 
														Descr						= IFNULL(P_Descr, Descr),
														UserType					= IFNULL(P_UserType, UserType),
														IsLoggedIn					= IFNULL(P_IsLoggedIn, IsLoggedIn),
														DisplayName					= IFNULL(P_DisplayName, DisplayName),
														RegisteredSource			= IFNULL(P_RegisteredSource, RegisteredSource),
														MailID						= IFNULL(P_MailID,MailID),
													
														DefaultMap					= IFNULL(P_DefaultMap, DefaultMap),
														DefaultMapType				= IFNULL(P_DefaultMapType, DefaultMapType),
														ModifiedBy					= IFNULL(P_CreatedBy, CreatedBy),
														LastUpdated					= NOW(3),
														RoleID                      = IFNULL(P_RoleID, RoleID),
														SuperID                     = IFNULL(P_SuperID, SuperID),
														UserImagePath               = P_UserImagePath,
														HasBranch					= IFNULL(P_HasBranch,HasBranch),
														Passcode					= IFNULL(P_Passcode,Passcode),
														UserTag						= P_UserTag
													WHERE UD_ID = V_UD_ID;
													
													
													
												IF P_Elock_access_level = 0 THEN
												BEGIN
													DELETE FROM UserElockEnable WHERE UE_ID = V_UE_ID;
												END;
												ELSE
												BEGIN
													
														IF (IFNULL(V_UE_ID,'')<>'') THEN
														BEGIN
																IF (IFNULL(V_Elock_access_level,0) <> P_Elock_access_level) THEN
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
											ELSE IF (IFNULL(C_D_ID,'')='') then
											BEGIN 
													IF NOT EXISTS (SELECT 'X' FROM UserDetail WHERE RMN = P_MobileNO AND UserId <> P_UserID LIMIT 1)THEN
													BEGIN 
														
														SQL_SAFE_UPDATES := 0;
														START TRANSACTION;
															UPDATE UserDetail
															SET UserName					= IFNULL(P_UserName, UserName),											
																IsApproved					= IFNULL(P_IsApproved,IsApproved),
																IsLockedOut					= IFNULL(P_IsLockedOut, IsLockedOut),
																LastLogin					= IFNULL(P_LastLogin,LastLogin), 
																Descr						= IFNULL(P_Descr, Descr),
																UserType					= IFNULL(P_UserType, UserType),
																IsLoggedIn					= IFNULL(P_IsLoggedIn, IsLoggedIn),
																DisplayName					= IFNULL(P_DisplayName, DisplayName),
																RegisteredSource			= IFNULL(P_RegisteredSource, RegisteredSource),
																MailID						= IFNULL(P_MailID,MailID),
															
																DefaultMap					= IFNULL(P_DefaultMap, DefaultMap),
																DefaultMapType				= IFNULL(P_DefaultMapType, DefaultMapType),
																ModifiedBy					= IFNULL(P_CreatedBy, CreatedBy),
																LastUpdated					= NOW(3),
																RoleID                      = IFNULL(P_RoleID, RoleID),
																SuperID                     = IFNULL(P_SuperID, SuperID),
																UserImagePath               = P_UserImagePath,
																HasBranch					= IFNULL(P_HasBranch,HasBranch),
																Passcode					= IFNULL(P_Passcode,Passcode),
																UserTag						= P_UserTag
															WHERE UD_ID = V_UD_ID;
															
															INSERT INTO AuditUserLog(UserName,Actions,CreatedBy,GrouploginID) 
															VALUES(P_UserName, 'Updated',P_CreatedBy,P_GrouploginID);
																					
															SQL_SAFE_UPDATES := 0;
															UPDATE Onboardprofile
															SET Userprofile = NUll			
															WHERE MobileNo = V_RMN; 
															
															UPDATE OTPAuth SET RMN = P_MobileNO WHERE UserName = P_UserName;
																	
															IF (IFNULL(C_OBP_ID,'')<>'')THEN 
															BEGIN																					
																	SQL_SAFE_UPDATES := 0;
																	
																	UPDATE Onboardprofile
																	SET Userprofile = V_ProfileID			
																	WHERE OBP_ID = C_OBP_ID;															
															END;
															ELSE IF (IFNULL(C_OBP_ID,'')='')THEN 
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
																
																	IF (IFNULL(V_UE_ID,'')<>'') THEN
																	BEGIN
																			IF (IFNULL(V_Elock_access_level,0) <> P_Elock_access_level) THEN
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