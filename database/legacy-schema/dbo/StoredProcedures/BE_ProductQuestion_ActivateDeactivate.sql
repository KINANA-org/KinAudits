

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_ProductQuestion_ActivateDeactivate]
@productId bigInt,
@questionId bigInt,
@isActive bit
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    Update productsQuestions 
	SET isActive = @isActive
	WHERE productId=@productId
	and questionId= @questionId
END

GO

