






CREATE PROCEDURE [dbo].[BE_Classifications_Update]
(
		@classificationName nvarchar(255)
      ,@classificationNameEN varchar(255)
      ,@parentClassificationId bigInt
      ,@segmentId   bigInt
      ,@isParentClassification bit
	   ,@isActive bit,
		@remarks nvarchar(255),
		@classificationId bigInt
)
AS
	SET NOCOUNT OFF;

			-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(c.classificationId) from classifications as c
	WHERE c.classificationName = @classificationName
	and c.classificationId != @classificationId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(c.classificationId) from classifications as c
	WHERE c.classificationNameEN = @classificationNameEn
	and c.classificationId != @classificationId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
Update  [classifications] 
Set

	   [classificationName] = @classificationName
      ,[classificationNameEN] =@classificationNameEn
      ,[parentClassificationId] =@parentClassificationId
      ,[segmentId] =@segmentId 
      ,[isParentClassification]=@isParentClassification
      ,[isActive] =@isActive
      ,[remarks] =@remarks
	  WHERE classificationId= @classificationId
	
SELECT * FROM classifications WHERE (classificationId = @classificationId)

GO

