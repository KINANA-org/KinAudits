






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Chain_Search]

@chainName nvarchar(255) = null,
@isActive bit = 1

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT * FROM chains 
	where( @chainName is null or chainName like '%' + @chainName + '%' OR @chainName is null or chainNameEN  LIKE '%' + @chainName + '%' )
	AND chainId != -1
	AND (isActive = @isActive)

END

GO

