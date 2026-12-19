

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_BrandQuestions_Insert]
@brandId bigInt,
@questionId bigInt,
@isActive bit
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    Insert into brandsQuestions ([brandId],[questionId],[isActive])
	
	VALUES(@brandId,@questionId,1)
END

GO

