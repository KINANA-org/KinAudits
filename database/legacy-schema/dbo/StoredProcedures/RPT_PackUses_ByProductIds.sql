

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_PackUses_ByProductIds]
@productId		varchar(MAX)
AS
BEGIN
DECLARE 
@packUseCount int
SELECT       @packUseCount= 
Count( Distinct packUses.packUseId)
FROM            packUses INNER JOIN
                         packs ON packUses.packUseId = packs.packUseId INNER JOIN
                         products ON packs.packId = products.packId
Where productId IN (Select Value from rpt_FnSplit(@productId))
If(@packUseCount>1)
begin
Select -99
end
else
begin
SELECT  Distinct
packUses.packUseId
FROM            packUses INNER JOIN
                         packs ON packUses.packUseId = packs.packUseId INNER JOIN
                         products ON packs.packId = products.packId
Where productId IN (Select Value from rpt_FnSplit(@productId))
end
END

GO

