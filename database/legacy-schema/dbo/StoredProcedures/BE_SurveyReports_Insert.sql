






Create PROCEDURE [dbo].[BE_SurveyReports_Insert]
(
	@surveyId int,
	@reportId bigInt,
	@isCoolerReport bit

)
AS
	SET NOCOUNT OFF;
Insert Into surveysReports 
      (
	  [reportId],
      [surveyId],
      [isCoolerReport])
values (
		@reportId,@surveyId ,@isCoolerReport
)

GO

