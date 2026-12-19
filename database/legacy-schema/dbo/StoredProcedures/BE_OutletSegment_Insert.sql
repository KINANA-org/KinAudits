






CREATE PROCEDURE [dbo].[BE_OutletSegment_Insert]
(
	@outletId bigint,
	@segmentId bigint,
	@outletOutputId bigint OUTPUT
)
AS
	SET NOCOUNT OFF;
	BEGIN TRY
INSERT INTO [outletsSegments] ([outletId], [segmentId]) VALUES (@outletId, @segmentId);
set @outletOutputId	= -1
END TRY	
	BEGIN CATCH
select @outletOutputId =  outletId FROM outletsSegments WHERE (outletId = @outletId) AND (segmentId = @segmentId)
END CATCH;

GO

