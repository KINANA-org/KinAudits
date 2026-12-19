
-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[SelectQuestionsByBrandID]

@brandId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT        brandsQuestions.*
FROM            brandsQuestions where brandId = @brandId

END

GO

