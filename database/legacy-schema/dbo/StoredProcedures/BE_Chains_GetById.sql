





-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Chains_GetById] 
@chainId			int

AS
BEGIN

SELECT        chainId, chainName, chainNameEN,isActive
FROM            chains
WHERE        (chainId = @chainId)
Union All
Select '-88' as chainId,N'حصري' as chainName,N'Modern Trade Chains' as chainNameEN ,1'isActive' 
WHERE        (@chainId=-88)
Union all
Select '-77',N'بدون سلسله' as chainName,N'Outlets (chains are not included)'  as chainNameEN,1'isActive'
WHERE        (@chainId=-77)
END

GO

