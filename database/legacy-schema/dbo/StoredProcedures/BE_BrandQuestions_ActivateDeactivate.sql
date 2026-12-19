

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_BrandQuestions_ActivateDeactivate]
@brandId bigInt,
@questionId bigInt,
@isActive bit
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    Update brandsQuestions 
	SET isActive = @isActive
	WHERE brandId=@brandId
	and questionId= @questionId
END

GO

