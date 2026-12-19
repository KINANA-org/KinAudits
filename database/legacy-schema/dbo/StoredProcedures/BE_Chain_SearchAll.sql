






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Chain_SearchAll]

@chainName nvarchar(255) = null


AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT * FROM chains 
	where( @chainName is null or chainName like '%' + @chainName + '%' OR @chainName is null or chainNameEN  LIKE '%' + @chainName + '%' )
	AND chainId != -1


END

GO

