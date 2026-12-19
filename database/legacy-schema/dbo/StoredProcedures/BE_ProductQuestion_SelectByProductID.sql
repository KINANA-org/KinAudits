






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_ProductQuestion_SelectByProductID]

@productId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT        productsQuestions.*
FROM            productsQuestions where productId = @productId

END

GO

