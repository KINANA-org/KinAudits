






CREATE PROCEDURE [dbo].[BE_OutletTypeSegment_Insert]
(
	@outletTypeId bigint,
	@segmentId bigint,
	@outletSegment bigint OUTPUT
)
AS
	SET NOCOUNT OFF;
BEGIN TRY
INSERT INTO [outletTypesSegments] ([outletTypeId], [segmentId]) VALUES (@outletTypeId, @segmentId);
set @outletSegment = -1
	END TRY	
	BEGIN CATCH
select @outletSegment =  outletTypeId FROM outletTypesSegments WHERE (outletTypeId = @outletTypeId) AND (segmentId = @segmentId)
END CATCH;

GO

