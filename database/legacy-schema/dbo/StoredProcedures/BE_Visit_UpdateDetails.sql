






CREATE PROCEDURE [dbo].[BE_Visit_UpdateDetails]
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
	@surveyorComments nvarchar(255),
	@Original_visitId bigint
)
AS
	SET NOCOUNT OFF;
UPDATE [visitDetails] SET [visitId] = @visitId, [startTime] = @startTime, [endTime] = @endTime, [visitPicPath] = @visitPicPath, [startLatitude] = @coord_X, [startLongitude] = @coord_Y, [eligibleFrom] = @eligibleFrom, [statusId] = @statusId, [failureReasonCode] = @failureReasonCode, [surveyorComments] = @surveyorComments WHERE (([visitId] = @Original_visitId));
	
SELECT visitId, startTime, endTime, visitPicPath, startLatitude, startLongitude, eligibleFrom, statusId, failureReasonCode, surveyorComments FROM visitDetails WHERE (visitId = @visitId)

GO

