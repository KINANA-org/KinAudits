



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_ProductsSurvey_Cold]

@visitId			int
AS
BEGIN
SELECT
                        X2.productId , 
						ISNULL(NULLIF(categories.categoryNameEN,''),categories.categoryName) as categoryName, 
						CONVERT(Varchar, packs.packSize) + ' ' + packSizeUnits.sizeUnitName AS productSize, 
						X1.visitId, 
						ISNULL(NULLIF(brands.brandName,''),brands.brandName) as brandName, 
                        ISNULL(NULLIF(questions.questionTextEN,''), questions.questionShortText) as questionShortText, 
						X1.answer, 
						surveysQuestions.questionOrder, 
						surveysQuestions.surveyId, 
						questions.questionId,
                              ROW_NUMBER() Over(Order By X2.productId) as Serial,(SELECT A1.answer AS Expr1
                                FROM            productsSurveys AS A1 INNER JOIN
                                                         productsQuestions AS N1 ON A1.surveyQuestionId = N1.surveyQuestionId INNER JOIN
                                                         questions AS Q1 ON N1.questionId = Q1.questionId 
                                                         
                                WHERE        (Q1.questionId = 46) AND (A1.visitId = @VisitID) AND (N1.productId = X2.productId)) AS Q1,
								(SELECT A1.answer AS Expr1
                                FROM            productsSurveys AS A1 INNER JOIN
                                                         productsQuestions AS N1 ON A1.surveyQuestionId = N1.surveyQuestionId INNER JOIN
                                                         questions AS Q1 ON N1.questionId = Q1.questionId 
                                                         
                                WHERE        (Q1.questionId = 47) AND (A1.visitId = @VisitID) AND (N1.productId = X2.productId)) AS Q2,
(SELECT A1.answer AS Expr1
                                FROM            productsSurveys AS A1 INNER JOIN
                                                         productsQuestions AS N1 ON A1.surveyQuestionId = N1.surveyQuestionId INNER JOIN
                                                         questions AS Q1 ON N1.questionId = Q1.questionId 
                                                         
                                WHERE        (Q1.questionId = 46) AND (A1.visitId = @VisitID) AND (N1.productId = X2.productId)) AS Q3,
								(SELECT A1.answer AS Expr1
                                FROM            productsSurveys AS A1 INNER JOIN
                                                         productsQuestions AS N1 ON A1.surveyQuestionId = N1.surveyQuestionId INNER JOIN
                                                         questions AS Q1 ON N1.questionId = Q1.questionId 
                                                         
                                WHERE        (Q1.questionId = 47) AND (A1.visitId = @VisitID) AND (N1.productId = X2.productId)) AS Q4
FROM            products AS X2 INNER JOIN
                         productsQuestions ON X2.productId = productsQuestions.productId INNER JOIN
                         productsSurveys AS X1 ON productsQuestions.surveyQuestionId = X1.surveyQuestionId INNER JOIN
                         categories ON X2.categoryId = categories.categoryId INNER JOIN
                         packs ON X2.packId = packs.packId INNER JOIN
                         packSizeUnits ON packs.sizeUnitId = packSizeUnits.sizeUnitId INNER JOIN
                         questions ON productsQuestions.questionId = questions.questionId INNER JOIN
                         brands ON X2.brandId = brands.brandId INNER JOIN
                         surveysQuestions ON questions.questionId = surveysQuestions.questionId
WHERE        (X1.visitId = @visitId)  AND
 (questions.questionId IN (44,46,47))
-- Order By Serial

END

GO

