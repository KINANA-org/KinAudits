






CREATE PROCEDURE [dbo].[BE_PackSegment_Insert]
(
	@segmentId bigint,
	@packId bigint,
	@isActive bit,
	@packsegemntID bigint OUTPUT
)
AS
	SET NOCOUNT OFF;
	BEGIN TRY
INSERT INTO [packsSegments] ([segmentId], [packId], [isActive]) VALUES (@segmentId, @packId, @isActive);
select @packsegemntID = -1
	END TRY	
	BEGIN CATCH
select @packsegemntID =  segmentId FROM packsSegments WHERE (packId = @packId) AND (segmentId = @segmentId)
END CATCH;

GO

