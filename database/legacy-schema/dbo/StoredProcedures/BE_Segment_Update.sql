






CREATE PROCEDURE [dbo].[BE_Segment_Update]
(
	@segmentName nvarchar(255),
	@segmentNameEN varchar(255),
	@industryId bigint,
	@storedInCoolers bit,
	@isActive bit,
	@remarks nvarchar(255),
	@Original_segmentId bigint,
	@segmentId bigint
)
AS
	SET NOCOUNT OFF;
		SET NOCOUNT OFF;
	-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(s.segmentId) from segments as s
	WHERE s.segmentName= @segmentName
	and S.segmentId != @Original_segmentId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(s.segmentId) from segments as s
	WHERE s.segmentNameEN= @segmentNameEN
	and S.segmentId != @Original_segmentId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
UPDATE [segments] SET [segmentName] = @segmentName, [segmentNameEN] = @segmentNameEN, [industryId] = @industryId, [storedInCoolers] = @storedInCoolers, [isActive] = @isActive, [remarks] = @remarks WHERE (([segmentId] = @Original_segmentId));
	
SELECT segmentId, segmentName, segmentNameEN, industryId, storedInCoolers, isActive, remarks FROM segments WHERE (segmentId = @segmentId)

GO

