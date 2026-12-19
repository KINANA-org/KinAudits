






Create PROCEDURE [dbo].[BE_Survey_SelectbyReportId]
@reportId bigINt
AS
	SET NOCOUNT ON;
SELECT        surveys.*
FROM            surveys
Inner Join surveysReports as SV
on SV.surveyId =surveys.surveyId
 
where surveys.surveyId !=2
and SV.reportId = @reportId

GO

