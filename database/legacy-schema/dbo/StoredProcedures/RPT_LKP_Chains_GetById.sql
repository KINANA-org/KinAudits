

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LKP_Chains_GetById] 
@chainId			int

AS
BEGIN

SELECT        chainId, chainName, chainNameEN
FROM            chains
WHERE        (chainId = @chainId)
Union All
Select '-88' as chainId,N'حصري' as chainName,N'Modern Trade Chains' as chainNameEN
WHERE        (@chainId=-88)
Union all
Select '-77',N'بدون سلسله',N'Outlets (chains are not included)'
WHERE        (@chainId=-77)
END

GO

