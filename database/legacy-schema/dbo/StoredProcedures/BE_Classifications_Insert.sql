






Create PROCEDURE [dbo].[BE_Classifications_Insert]
(
		@classificationName nvarchar(255)
      ,@classificationNameEN varchar(255)
      ,@parentClassificationId bigInt
      ,@segmentId   bigInt
      ,@isParentClassification bit
	   ,@isActive bit,
		@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;

			-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(c.classificationId) from classifications as c
	WHERE c.classificationName = @classificationName
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(c.classificationId) from classifications as c
	WHERE c.classificationNameEN = @classificationNameEn
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
INSERT INTO [classifications] (


	   [classificationName]
      ,[classificationNameEN]
      ,[parentClassificationId]
      ,[segmentId]
      ,[isParentClassification]
      ,[isActive]
      ,[remarks]
) 
VALUES (@classificationName, @classificationNameEn,@parentClassificationId,@segmentId, @isParentClassification, @isActive, @remarks);
	
SELECT * FROM classifications WHERE (classificationId = SCOPE_IDENTITY())

GO

