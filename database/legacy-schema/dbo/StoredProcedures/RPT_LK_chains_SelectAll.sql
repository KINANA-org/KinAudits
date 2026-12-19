


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[RPT_LK_chains_SelectAll]

AS
BEGIN
SELECT        chainId, chainName, chainNameEN
FROM            chains
WHERE        (isActive = 1)

END

GO

