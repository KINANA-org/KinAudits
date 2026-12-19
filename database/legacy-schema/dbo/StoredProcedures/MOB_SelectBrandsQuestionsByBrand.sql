
-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_SelectBrandsQuestionsByBrand]
	-- Add the parameters for the stored procedure here
	@brandId bigint
    
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT    brandsQuestions.questionId,brandsQuestions.surveyQuestionId
FROM            brandsQuestions INNER JOIN
                         surveysQuestions ON brandsQuestions.questionId = surveysQuestions.questionId
WHERE        (brandsQuestions.brandId = @brandId and surveysQuestions.surveyId=3) and brandsQuestions.isActive=1
ORDER BY surveysQuestions.questionOrder
END

GO

