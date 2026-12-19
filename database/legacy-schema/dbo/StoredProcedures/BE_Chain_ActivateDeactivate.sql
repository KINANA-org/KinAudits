






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Chain_ActivateDeactivate]
@chainId bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE chains SET chains.isActive = @isActive where chainId = @chainId  
END

GO

