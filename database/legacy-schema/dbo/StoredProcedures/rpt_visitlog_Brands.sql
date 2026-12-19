




-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[rpt_visitlog_Brands]
@visitId			int
AS
BEGIN

SELECT        BR1.brandId, 
			  ISNULL(NULLIF(BR1.brandNameEN,''),BR1.brandName) as brandName, 
			  questions.questionId, 
			  ISNULL(NULLIF(questions.questionTextEN,''),questions.questionText) as questionText, 
			  brandsSurveys.visitId, 
			  brandsSurveys.answer,
(SELECT       Convert(bigint, brandsSurveys.answer)
                         
FROM            brandsSurveys INNER JOIN
                         brandsQuestions ON brandsSurveys.surveyQuestionId = brandsQuestions.surveyQuestionId INNER JOIN
                         brands ON brandsQuestions.brandId = brands.brandId INNER JOIN
                         questions ON brandsQuestions.questionId = questions.questionId 
Where brandsSurveys.visitId=@visitId and brandsQuestions.questionId =42 and brands.brandId=BR1.brandId) as Q1,
(SELECT       SUM(Convert(bigint, brandsSurveys.answer))
                         
FROM            brandsSurveys INNER JOIN
                         brandsQuestions ON brandsSurveys.surveyQuestionId = brandsQuestions.surveyQuestionId INNER JOIN
                         brands ON brandsQuestions.brandId = brands.brandId INNER JOIN
                         questions ON brandsQuestions.questionId = questions.questionId 
Where brandsSurveys.visitId=@visitId and brandsQuestions.questionId =42 And brands.segmentId=BR1.segmentId) as Q2,
(SELECT       Convert(bigint, brandsSurveys.answer)
                         
FROM            brandsSurveys INNER JOIN
                         brandsQuestions ON brandsSurveys.surveyQuestionId = brandsQuestions.surveyQuestionId INNER JOIN
                         brands ON brandsQuestions.brandId = brands.brandId INNER JOIN
                         questions ON brandsQuestions.questionId = questions.questionId 
Where brandsSurveys.visitId=@visitId and brandsQuestions.questionId =46 and brands.brandId=BR1.brandId) as Q3,
(SELECT       SUM(Convert(bigint, brandsSurveys.answer))
                         
FROM            brandsSurveys INNER JOIN
                         brandsQuestions ON brandsSurveys.surveyQuestionId = brandsQuestions.surveyQuestionId INNER JOIN
                         brands ON brandsQuestions.brandId = brands.brandId INNER JOIN
                         questions ON brandsQuestions.questionId = questions.questionId 
Where brandsSurveys.visitId=@visitId and brandsQuestions.questionId =46 And brands.segmentId=BR1.segmentId) as Q4


FROM            brandsSurveys INNER JOIN
                         brandsQuestions ON brandsSurveys.surveyQuestionId = brandsQuestions.surveyQuestionId INNER JOIN
                         brands BR1 ON brandsQuestions.brandId =  BR1.brandId INNER JOIN
                         questions ON brandsQuestions.questionId = questions.questionId 
Where brandsSurveys.visitId=@visitId and brandsQuestions.questionId in (72)

END

GO

