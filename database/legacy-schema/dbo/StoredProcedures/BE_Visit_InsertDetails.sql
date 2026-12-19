






CREATE PROCEDURE [dbo].[BE_Visit_InsertDetails]
(
	@visitId bigint,
	@startTime datetime,
	@endTime datetime,
	@visitPicPath nvarchar(255),
	@coord_X float,
	@coord_Y float,
	@eligibleFrom date,
	@statusId bigint,
	@failureReasonCode bigint,
	@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;
INSERT INTO [visitDetails] ([visitId], [startTime], [endTime], [visitPicPath], [startLatitude], [startLongitude], [eligibleFrom], [statusId], [failureReasonCode], [surveyorComments]) VALUES (@visitId, @startTime, @endTime, @visitPicPath, @coord_X, @coord_Y, @eligibleFrom, @statusId, @failureReasonCode, @remarks);
	
SELECT visitId, startTime, endTime, visitPicPath, startLatitude, startLongitude, eligibleFrom, statusId, failureReasonCode, [surveyorComments] FROM visitDetails WHERE (visitId = @visitId)

GO

