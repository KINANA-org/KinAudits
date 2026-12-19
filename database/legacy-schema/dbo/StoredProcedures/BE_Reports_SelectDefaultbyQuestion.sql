

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Reports_SelectDefaultbyQuestion]
	@questionId bigInt
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;
	SELECT  DISTINCT R.[reportId]
		,R.[reportName]
      ,R.[reportNameEN]
      ,R.[reportTypeId]
      ,R.[isAppRecord]
      ,R.[isActive]
	  ,R.[isDefault]
      ,ISNULL(R.[remarks],'')'remarks','0' as 'surveyId','0' as 'hasAnswerChoices'  from reports as R
Inner join reportsQuestions as RQ
On RQ.reportId= R.reportId
WHERE RQ.questionId= @questionId
and R.isDefault = 1
END

GO

