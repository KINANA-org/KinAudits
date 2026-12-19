

CREATE PROCEDURE [dbo].[RPT_Chains_GetByChainName]

@chainName		nvarchar(255)

AS
BEGIN

SELECT        chainId, chainName
FROM            chains
WHERE        (chains.chainName = @chainName)

END

GO

