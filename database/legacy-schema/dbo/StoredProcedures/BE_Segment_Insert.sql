






CREATE PROCEDURE [dbo].[BE_Segment_Insert]
(
	@segmentName nvarchar(255),
	@segmentNameEN varchar(255),
	@industryId bigint,
	@storedInCoolers bit,
	@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;
	-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(s.segmentId) from segments as s
	WHERE s.segmentName= @segmentName
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(s.segmentId) from segments as s
	WHERE s.segmentNameEN= @segmentNameEN
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
INSERT INTO [segments] ([segmentName], [segmentNameEN], [industryId], [storedInCoolers],  [remarks]) VALUES (@segmentName, @segmentNameEN, @industryId, @storedInCoolers, @remarks);

GO

