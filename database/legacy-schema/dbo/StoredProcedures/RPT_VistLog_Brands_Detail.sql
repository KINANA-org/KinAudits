



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_VistLog_Brands_Detail]
@visitId			int
AS
BEGIN

SELECT        
			brands.brandId, ISNULL(NULLIF(CAST(brands.brandNameEN as nvarchar(MAX)),''), brands.brandName) as brandName, 
			brandsQuestions.questionId,  ISNULL(NULLIF(CAST(questions.questionTextEN as nvarchar),''), questions.questionText) as questionText, 
            ISNULL(NULLIF(CAST(brandsSurveys.answerEN as nvarchar),''), brandsSurveys.answer) as answer, 
			brandsSurveys.visitId
FROM            brands INNER JOIN
                         brandsQuestions ON brands.brandId = brandsQuestions.brandId INNER JOIN
                         brandsSurveys ON brandsQuestions.surveyQuestionId = brandsSurveys.surveyQuestionId INNER JOIN
                         questions ON brandsQuestions.questionId = questions.questionId
WHERE        (brandsSurveys.visitId = @visitId)

END

GO

