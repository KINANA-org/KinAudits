






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Category_ActivateDeactivate]
@categoryId bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE categories SET categories.isActive = @isActive where categoryId = @categoryId  
END

GO

