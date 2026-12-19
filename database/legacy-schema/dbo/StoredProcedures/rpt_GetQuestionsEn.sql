


CREATE PROCEDURE [dbo].[rpt_GetQuestionsEn] 
@questionId		int
AS
BEGIN

SELECT        questionId, questionTextEN
FROM            questions
Where questionId=@questionId

END

GO

