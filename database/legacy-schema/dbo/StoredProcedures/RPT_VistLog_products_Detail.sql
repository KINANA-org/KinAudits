



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_VistLog_products_Detail]
@visitId			int
AS
BEGIN

SELECT        
			products.productId, ISNULL(NULLIF(CAST(products.productNameEN as nvarchar(MAX)),''), products.productName) as productName, 
			productsQuestions.questionId,  ISNULL(NULLIF(CAST(questions.questionTextEN as nvarchar),''), questions.questionText) as questionText, 
            ISNULL(NULLIF(CAST(productsSurveys.answerEN as nvarchar),''), productsSurveys.answer) as answer, 
			productsSurveys.visitId
FROM            products INNER JOIN
                         productsQuestions ON products.productId = productsQuestions.productId INNER JOIN
                         productsSurveys ON productsQuestions.surveyQuestionId = productsSurveys.surveyQuestionId INNER JOIN
                         questions ON productsQuestions.questionId = questions.questionId
WHERE        (productsSurveys.visitId = @visitId)

END

GO

